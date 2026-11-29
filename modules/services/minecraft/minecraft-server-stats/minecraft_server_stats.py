#!/usr/bin/env python3

import json
import os
import re
from contextlib import suppress
from datetime import datetime
from http.server import BaseHTTPRequestHandler, HTTPServer
from typing import Any, cast

from mctools import PINGClient, RCONClient
from mctools.errors import MCToolsError

MC_HOST = os.getenv("MC_HOST", "localhost")
MC_PORT = int(os.getenv("MC_PORT", "25565"))
RCON_HOST = os.getenv("MC_RCON_HOST", "localhost")
RCON_PORT = int(os.getenv("MC_RCON_PORT", "25575"))

rcon_client: RCONClient | None = None
last_online: datetime | None = None


def send_rcon_command(command: str):
    global rcon_client

    try:
        if rcon_client is None:
            rcon_client = RCONClient(
                RCON_HOST, RCON_PORT, format_method=RCONClient.REMOVE, timeout=5
            )
            rcon_client.login(os.environ["MC_RCON_PASSWORD"])

        return cast(str, rcon_client.command(command))

    except OSError, MCToolsError:
        if rcon_client:
            with suppress(OSError, MCToolsError):
                rcon_client.stop()
        rcon_client = None
        raise


class MCServerStatsHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        global last_online

        data: dict[str, Any] = {
            key: None for key in ["server_name", "player_count", "tps", "last_activity"]
        }

        try:
            with PINGClient(MC_HOST, MC_PORT, format_method=PINGClient.REMOVE) as ping_client:
                data["server_name"] = cast(dict[str, Any], ping_client.get_stats())["description"]

            if player_count_match := PLAYER_COUNT_REGEX.search(send_rcon_command("list")):
                data["player_count"] = f"{player_count_match[1]}/{player_count_match[2]}"
            if tps_match := TPS_REGEX.search(send_rcon_command("neoforge tps")):
                data["tps"] = tps_match[1]

            now = datetime.now()
            if player_count_match and int(player_count_match[1]) > 0:
                last_online = now
                data["last_activity"] = "now"
            elif last_online is None:
                data["last_activity"] = "never"
            else:
                minutes = int((now - last_online).total_seconds()) // 60
                data["last_activity"] = (
                    f"{minutes}m ago"
                    if minutes < 60
                    else f"{minutes // 60}h ago"
                    if minutes < 1440
                    else f"{minutes // 1440}d ago"
                )

            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps(data).encode())

        except OSError, MCToolsError:
            self.send_response(503)
            self.end_headers()


PLAYER_COUNT_REGEX = re.compile(r"There are (\d+) of a max of (\d+)")
TPS_REGEX = re.compile(r"Overall.*?([\d.]+) TPS")


if __name__ == "__main__":
    host = os.getenv("MC_STATS_HOST", "localhost")
    port = int(os.getenv("MC_STATS_PORT", "25585"))
    HTTPServer((host, port), MCServerStatsHandler).serve_forever()
