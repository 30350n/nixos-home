{
    lib,
    buildDotnetModule,
    dotnetCorePackages,
    fetchFromGitHub,
    ffmpeg-headless,
    mkvtoolnix-cli,
    which,
}:
buildDotnetModule {
    pname = "mediathekarr";
    version = "2.0-beta.1";

    src = fetchFromGitHub {
        owner = "PCJones";
        repo = "MediathekArr";
        rev = "ed748b94a74d6fd961089b55082840f0d9e690cc";
        hash = "sha256-0sO8hdJgRVrtEPgJzhsohOOzkJObrpoaPPvcYWq9SLI=";
    };

    projectFile = [
        "MediathekArrServer/MediathekArrServer.csproj"
        "MediathekArr/MediathekArrDownloader.csproj"
    ];
    executables = ["MediathekArrServer" "MediathekArrDownloader"];
    nugetDeps = ./package-deps.json;

    dotnet-sdk = dotnetCorePackages.sdk_10_0;
    dotnet-runtime = dotnetCorePackages.aspnetcore_10_0;

    dotnetRestoreFlags = ["-v:diag"];

    makeWrapperArgs = ["--prefix PATH : ${lib.makeBinPath [ffmpeg-headless mkvtoolnix-cli which]}"];

    postInstall = ''
        mkdir -p $out/lib/mediathekarr/static
        cp -rT --no-preserve=mode MediathekArr/static $out/lib/mediathekarr/static
    '';

    meta.mainProgram = "MediathekArrDownloader";
}
