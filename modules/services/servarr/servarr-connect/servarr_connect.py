#!/usr/bin/env python3

import asyncio
import json
import logging
import re
from pathlib import Path
from urllib.parse import urlparse

import httpx

logger = logging.getLogger()
logging.basicConfig(level=logging.INFO, format="%(levelname)s:%(name)s %(message)s")
logging.getLogger("httpx").setLevel(logging.WARNING)

HOST_ADDRESS = "@hostAddress@"
VPN_NAMESPACE_ADDRESS = "@vpnNamespaceAddress@"

RADARR_PORT = int("@radarrPort@")
RADARR_API = f"http://{VPN_NAMESPACE_ADDRESS}:{RADARR_PORT}/api/v3"
RADARR_CONFIG_FILE = Path("@radarrConfigFile@")
RADARR_ROOT_FOLDER = "@radarrRootFolder@"

SONARR_PORT = int("@sonarrPort@")
SONARR_API = f"http://{VPN_NAMESPACE_ADDRESS}:{SONARR_PORT}/api/v3"
SONARR_CONFIG_FILE = Path("@sonarrConfigFile@")
SONARR_ROOT_FOLDER = "@sonarrRootFolder@"

PROWLARR_PORT = int("@prowlarrPort@")
PROWLARR_API = f"http://{VPN_NAMESPACE_ADDRESS}:{PROWLARR_PORT}/api/v1"
PROWLARR_CONFIG_FILE = Path("@prowlarrConfigFile@")

TRANSMISSION_PORT = int("@transmissionPort@")
TRANSMISSION_CREDENTIALS_FILE = Path("@transmissionCredentialsFile@")

MEDIATHEKARR_PORT = int("@mediathekArrPort@")
MEDIATHEKARR_API = f"http://localhost:{MEDIATHEKARR_PORT}/api"


def get_apikey(config_file: Path):
    config_str = config_file.read_text()
    match = API_KEY_REGEX.search(config_str)
    assert match
    return match[1]


API_KEY_REGEX = re.compile(r"<ApiKey>(\w+)</ApiKey>")


async def wait_for_service(
    client: httpx.AsyncClient, api: str, apikey: str | None = None, check_url: str = "system/status"
):
    url = f"{api}/{check_url}"
    headers = {"X-Api-Key": apikey} if apikey else {}
    for i in range(30, 0, -1):
        try:
            response = await client.get(url, headers=headers, timeout=1.0)
            if response.status_code == 200:
                return
        except httpx.HTTPError:
            if i == 1:
                raise
        await asyncio.sleep(1.0)
    raise TimeoutError(f"failed to connect to '{url}'")


async def api_call(
    client: httpx.AsyncClient, method: str, url: str, apikey: str, json: dict | None = None
):
    response = await client.request(method, url, headers={"X-Api-Key": apikey}, json=json)
    logger.info("%s %d %s %s", method, response.status_code, url, json or "")
    if response.is_error:
        logger.error(response.text)
        response.raise_for_status()
    return response.json()


def _get_field(template, name):
    return next(field for field in template["fields"] if field["name"] == name)


async def setup_download_client(
    client: httpx.AsyncClient,
    api: str,
    apikey: str,
    schema: str,
    fields: dict,
    name: str | None = None,
):
    name = name or schema
    download_clients: list[dict] = await api_call(client, "GET", f"{api}/downloadclient", apikey)
    if data := next((c for c in download_clients if c["name"] == name), None):
        method = "PUT"
        url = f"{api}/downloadclient/{data['id']}"
    else:
        schemata: list[dict] = await api_call(client, "GET", f"{api}/downloadclient/schema", apikey)
        data = next(s for s in schemata if s["implementation"] == schema)
        method = "POST"
        url = f"{api}/downloadclient"

    for key, value in fields.items():
        _get_field(data, key)["value"] = value

    data["name"] = name
    data["enable"] = True

    await api_call(client, method, url, apikey, data)


async def add_root_folder(client: httpx.AsyncClient, api: str, apikey: str, root_folder: str):
    root_folders = {f["path"] for f in await api_call(client, "GET", f"{api}/rootfolder", apikey)}
    if root_folder not in root_folders:
        await api_call(client, "POST", f"{api}/rootfolder", apikey, {"path": root_folder})


async def setup_prowlarr_app(
    client: httpx.AsyncClient,
    api: str,
    apikey: str,
    app: str,
    app_port: int,
    app_apikey: str,
):
    applications: list[dict] = await api_call(client, "GET", f"{api}/applications", apikey)
    if data := next((a for a in applications if a["implementation"] == app), None):
        method = "PUT"
        url = f"{api}/applications/{data['id']}"
    else:
        schemata: list[dict] = await api_call(client, "GET", f"{api}/applications/schema", apikey)
        data = next(s for s in schemata if s["implementation"] == app)
        method = "POST"
        url = f"{api}/applications"

    _get_field(data, "prowlarrUrl")["value"] = f"http://localhost:{urlparse(api).port}"
    _get_field(data, "baseUrl")["value"] = f"http://localhost:{app_port}"
    _get_field(data, "apiKey")["value"] = app_apikey
    data["name"] = app
    data["enable"] = True
    data["syncLevel"] = "fullSync"

    await api_call(client, method, url, apikey, data)


async def setup_prowlarr_indexer(
    client: httpx.AsyncClient, api: str, apikey: str, schema: str, url: str, name: str | None = None
):
    name = name or schema
    indexers: list[dict] = await api_call(client, "GET", f"{api}/indexer", apikey)
    if data := next((indexer for indexer in indexers if indexer["name"] == name), None):
        method = "PUT"
        request_url = f"{api}/indexer/{data['id']}"
    else:
        schemata: list[dict] = await api_call(client, "GET", f"{api}/indexer/schema", apikey)
        data = next(s for s in schemata if s["name"] == schema)
        data["appProfileId"] = (await api_call(client, "GET", f"{api}/appprofile", apikey))[0]["id"]
        method = "POST"
        request_url = f"{api}/indexer"

    _get_field(data, "baseUrl")["value"] = url
    data["name"] = name
    data["enable"] = True

    await api_call(client, method, request_url, apikey, data)


async def main():
    radarr_apikey = get_apikey(RADARR_CONFIG_FILE)
    sonarr_apikey = get_apikey(SONARR_CONFIG_FILE)
    prowlarr_apikey = get_apikey(PROWLARR_CONFIG_FILE)

    transmission_credentials = json.loads(TRANSMISSION_CREDENTIALS_FILE.read_text())
    transmission_fields = {
        "host": "localhost",
        "port": TRANSMISSION_PORT,
        "username": transmission_credentials["rpc-username"],
        "password": transmission_credentials["rpc-password"],
    }

    async with httpx.AsyncClient(timeout=30.0) as client:
        await wait_for_service(client, RADARR_API, radarr_apikey)
        await wait_for_service(client, SONARR_API, sonarr_apikey)
        await wait_for_service(client, PROWLARR_API, prowlarr_apikey)
        await wait_for_service(client, MEDIATHEKARR_API, check_url="?t=caps")

        await add_root_folder(client, RADARR_API, radarr_apikey, RADARR_ROOT_FOLDER)
        await setup_prowlarr_app(
            client, PROWLARR_API, prowlarr_apikey, "Radarr", RADARR_PORT, radarr_apikey
        )
        await setup_download_client(
            client, RADARR_API, radarr_apikey, "Transmission", transmission_fields
        )

        await add_root_folder(client, SONARR_API, sonarr_apikey, SONARR_ROOT_FOLDER)
        await setup_prowlarr_app(
            client, PROWLARR_API, prowlarr_apikey, "Sonarr", SONARR_PORT, sonarr_apikey
        )
        await setup_download_client(
            client, SONARR_API, sonarr_apikey, "Transmission", transmission_fields
        )
        await setup_download_client(
            client,
            SONARR_API,
            sonarr_apikey,
            "Sabnzbd",
            {
                "host": HOST_ADDRESS,
                "port": MEDIATHEKARR_PORT,
                "urlBase": "download",
                "apiKey": "x",
            },
            "MediathekArr",
        )

        await setup_prowlarr_indexer(
            client,
            PROWLARR_API,
            prowlarr_apikey,
            "Generic Newznab",
            f"http://{HOST_ADDRESS}:{MEDIATHEKARR_PORT}",
            "MediathekArr",
        )


if __name__ == "__main__":
    asyncio.run(main())
