{
    fetchPypi,
    python3Packages,
}: let
    mctools = python3Packages.buildPythonPackage rec {
        pname = "mctools";
        version = "1.4.1";

        src = fetchPypi {
            inherit pname version;
            hash = "sha256-W40od1htPo7nXMjsWiKAQA4asIk3nHqp3i4MfSkNfvw=";
        };

        pyproject = true;
        build-system = [python3Packages.setuptools];
        pythonImportsCheck = ["mctools"];
    };
in
    python3Packages.buildPythonApplication {
        pname = "minecraft-server-stats";
        version = "1.0";
        pyproject = false;
        dontUnpack = true;
        dependencies = [mctools];
        installPhase = ''
            install -Dm755 ${./minecraft_server_stats.py} $out/bin/minecraft-server-stats
        '';
    }
