{ lib, ... }: {
  cloud.caddy.settings.apps.http.servers.default.routes = lib.singleton {
    match = lib.singleton {
      host = [ "geofeed.nichi.co" ];
      path = [ "/geofeed" ];
    };
    handle = lib.singleton {
      handler = "static_response";
      status_code = 200;
      headers = {
        Content-Type = [ "application/geofeed+csv" ];
        Cache-Control = [ "max-age=3600, public" ];
      };
      body =
        lib.concatStringsSep "\r\n" [
          "2a0c:b641:69c:cb00::/56,CH,CH-ZH,Zurich,"
          "2a0c:b641:69c:cd00::/56,CN,CN-BJ,Beijing,"
          "2a0c:b641:69c:ce00::/60,JP,JP-13,Tokyo,"
          "2a0c:b641:69c:ce10::/60,CH,CH-ZH,Zurich,"
          "2a0c:b641:69c:ce20::/60,CH,CH-ZH,Zurich,"
          "2a0c:b641:69c:cf10::/60,CH,CH-ZH,Zurich,"
        ]
        + "\r\n";
    };
  };
}
