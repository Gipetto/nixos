{ pkgs, ... }:

{
  security.acme = {
    acceptTerms = true;
    certs."casa.topfroggraphics.com" = {
      dnsProvider = "zoneedit";
      environmentFile = "/var/lib/acme/zoneedit.env";
      postRun = ''
        containers="$(${pkgs.docker}/bin/docker container ls --all --filter 'name=^/nginx$' --format '{{.State}}')" || exit $?
        if [ "$containers" != running ]; then
          exit 0
        fi

        ${pkgs.docker}/bin/docker exec nginx nginx -s reload
      '';
    };
  };
}
