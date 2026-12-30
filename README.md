# Docker Image for Open Source CPAP Analysis Reporter (OSCAR)

[![Docker Image Version (latest semver)](https://img.shields.io/docker/v/rogerrum/docker-oscar)](https://hub.docker.com/r/rogerrum/docker-oscar/tags)
[![license](https://img.shields.io/github/license/rogerrum/docker-oscar)](https://github.com/rogerrum/docker-oscar/blob/main/LICENSE)
[![DockerHub pulls](https://img.shields.io/docker/pulls/rogerrum/docker-oscar.svg)](https://hub.docker.com/r/rogerrum/docker-oscar/)
[![DockerHub stars](https://img.shields.io/docker/stars/rogerrum/docker-oscar.svg)](https://hub.docker.com/r/rogerrum/docker-oscar/)
[![GitHub stars](https://img.shields.io/github/stars/rogerrum/docker-oscar.svg)](https://github.com/rogerrum/docker-oscar)
[![Contributors](https://img.shields.io/github/contributors/rogerrum/docker-oscar.svg)](https://github.com/rogerrum/docker-oscar/graphs/contributors)
[![Docker Image CI](https://github.com/rogerrum/docker-oscar/actions/workflows/docker-image.yml/badge.svg)](https://github.com/rogerrum/docker-oscar/actions/workflows/docker-image.yml)


A Docker image for **[OSCAR](https://www.sleepfiles.com/OSCAR/)** to run inside Docker container and access it remotely using web browser.

The image is based on [LinuxServer.io's Selkies baseimage](https://docs.linuxserver.io/images/docker-baseimage-selkies/), which streams the desktop over WebRTC instead of VNC. The container serves **HTTPS only** on port `3001` using a self-signed certificate (accept the browser warning, or terminate TLS at a reverse proxy in front of it).

> **Upgrading from an older docker-oscar (OSCAR 1.7.1 / VNC)?** This is a breaking change: the data folder, access port and protocol all changed, and OSCAR itself needs to run a one-time data migration. See **[MIGRATION.md](MIGRATION.md)** before you upgrade an existing container if you want to keep your CPAP history.

Repository name in Docker Hub: **[rogerrum/docker-oscar](https://hub.docker.com/r/rogerrum/docker-oscar/)**  
Repository name in ghcr.io: **[ghcr.io/rogerrum/docker-oscar](https://ghcr.io/rogerrum/docker-oscar)**

Published via **automated build** mechanism  

See **[CHANGELOG.md](CHANGELOG.md)** for release history.

![img.png](https://raw.githubusercontent.com/rogerrum/docker-oscar/main/.github/demo-img.png)


## Docker Run
To simply do a quick and dirty run of the Oscar container:
```
docker run \
    -d --rm \
    --name oscar \
    --shm-size=1gb \
    -v=${pwd}/oscar-data:/config/Documents/OSCAR_Data \
    -v=${pwd}/oscar-data-20:/config/Documents/OSCAR20_Data \
    -v=${pwd}/SDCARD:/config/SDCARD \
    -v=${pwd}/oscar-config:/config/.config \
    --publish=3000:3000 \
    --publish=3001:3001 \
     rogerrum/docker-oscar
  
```
Then open **https://localhost:3001** in your browser (accepting the self-signed certificate warning).

> The `oscar-data:/config/Documents/OSCAR_Data` line mounts your old OSCAR 1.x
> data folder (if you have one) so you can import it from inside OSCAR 2 --
> see [MIGRATION.md](MIGRATION.md). **Remove that line if you don't have any
> existing v1 data.**

> **Why mount `/config/.config`?** OSCAR's own settings (remembered data
> folder, last shutdown state, etc.) are stored under
> `/config/.config/OSCAR_Team`, not inside `OSCAR20_Data`. Without
> persisting it, OSCAR re-runs its first-start setup wizard on every
> container restart, even though your actual CPAP data is untouched.

To stop the container simply run:
```
$ docker stop oscar
```
To remove the container simply run:
```
$ docker rm oscar
```

## Docker Compose
If you don't want to type out these long **Docker** commands, you could
optionally use [docker-compose](https://docs.docker.com/compose/) to set up your
image. Just download the repo and run it like so:

```yaml
version: '3.8'
services:
  oscar:
    image: rogerrum/docker-oscar:latest
    container_name: oscar
    restart: unless-stopped
    ports:
      - 3000:3000
      - 3001:3001
    shm_size: "1gb"
    volumes:
      - ./oscar-data:/config/Documents/OSCAR_Data:rw  # remove if you don't have v1 data
      - ./oscar-data-20:/config/Documents/OSCAR20_Data:rw
      - ./SDCARD:/config/SDCARD:rw
      - ./oscar-config:/config/.config:rw
    environment:
      TZ: "America/Chicago"
```

To start the container run:
```
$ docker-compose up -d
```

## Ports and avoiding the self-signed certificate warning

The container exposes two ports, both serving the same OSCAR desktop:

| Port | Protocol | Intended use |
|------|----------|--------------|
| `3000` | HTTP | For a reverse proxy to connect to -- let the proxy terminate real TLS and forward plain HTTP here |
| `3001` | HTTPS (self-signed) | For direct browser access with no proxy in front |

Browsers require a secure context (HTTPS, or `localhost`) for the WebRTC/WebCodecs streaming to work, so if you connect directly without a reverse proxy you'll always hit **3001** and see a self-signed certificate warning the first time. There are two ways to get rid of that warning:

### Option A -- put a reverse proxy in front (recommended for anything beyond localhost)

Point a reverse proxy (e.g. [SWAG](https://github.com/linuxserver/docker-swag), Traefik, Caddy, or plain Nginx) at the container's **port `3000`** (not 3001) and let the proxy handle real TLS, e.g. via Let's Encrypt. Your browser then only ever talks to the proxy over a trusted certificate.

Key requirements (see [LinuxServer's reverse proxy guide](https://docs.linuxserver.io/selkies/user-guide/reverse-proxy/) for full detail):
- Proxy the whole container as a single location -- don't split up paths, Selkies routes everything itself.
- Pass WebSocket upgrade headers through (`Upgrade` / `Connection: upgrade`) -- the desktop stream rides over a WebSocket.
- Use long read/send timeouts (an hour is recommended) -- sessions are long-lived.
- Disable response/request buffering (`proxy_buffering off`, `proxy_request_buffering off`).

Minimal Nginx example:
```nginx
server {
    listen 443 ssl;
    server_name oscar.example.org;

    # your ssl_certificate / ssl_certificate_key here

    location / {
        proxy_pass http://<docker-host>:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
        proxy_buffering off;
        proxy_request_buffering off;
    }
}
```

### Option B -- bring your own certificate, no proxy needed

The self-signed certificate is generated on first start at `/config/ssl/cert.pem` and `/config/ssl/cert.key` inside the container -- i.e. under whatever host path you mount to `/config`. Drop your own certificate and key in their place (same filenames) and Selkies picks them up automatically within about 30 seconds, no container restart required.

## Automatic configuration for downloading SD card data using ezSahre (Optional) 

The docker image contains additional cronjob that pulls files from an [ezShare](https://www.aliexpress.us/item/3256805687404143.html) wifi SD card adpater.

### Steps for EZShare data cron

- [ezShare](https://www.aliexpress.us/item/3256805687404143.html) wifi SD adapter and an SD card, be sure to chose the combo for around $24! Configured and installed in your CPAP machine
- USB wifi adapter or Raspberry PI connected with wired and wifi (I use raspberry pi 3 which is connected using wired and using wifi to connect to ezShare)

### Steps for configuring Wifi if connected using Wired for network and wifi for ezshare
edit file `sudo vi /etc/netplan/50-cloud-init.yaml` 

Add following lines under `network`

```
    wifis:
        wlan0:
            optional: true
            access-points:
                "ezShareSSD":
                    password: "ezShare-PASSORD"
            dhcp4: true
```
Save and then
```
sudo netplan --debug try
sudo netplan --debug generate
sudo netplan --debug apply
```

and finally reboot

```
$ sudo reboot
```
When its back up you should be able to SSH in and ping 192.168.4.1 which is the ezShare card.


```yaml
version: '3.8'
services:
  oscar:
    image: rogerrum/docker-oscar:latest
    container_name: oscar
    restart: unless-stopped
    ports:
      - 3000:3000
      - 3001:3001
    shm_size: "1gb"
    volumes:
      - ./oscar-data:/config/Documents/OSCAR_Data:rw  # remove if you don't have v1 data
      - ./oscar-data-20:/config/Documents/OSCAR20_Data:rw
      - ./SDCARD:/config/SDCARD:rw
      - ./oscar-config:/config/.config:rw
    environment:
      TZ: "America/Chicago"
      CRON_HOUR: 11
      CRON_MIN: 00
```

To start the container run:
```
$ docker-compose up -d
```
cron job is created only when env CRON_HOUR and CRON_MIN are passed.

### Additional Docker image for transferring data (Used as Kube Cron Job)

Repository name in Docker Hub: **[rogerrum/docker-oscar-cron](https://hub.docker.com/r/rogerrum/docker-oscar-cron/)**
Repository name in ghcr.io: **[rogerrum/docker-oscar-cron](https://ghcr.io/rogerrum/docker-oscar-cron)**

This is how I am using the cron on my Kube cluster
https://github.com/rogerrum/k8s-gitops/blob/main/main/homelab/oscar/templates/cronjob.yaml


## Issues
https://github.com/rogerrum/docker-oscar/issues

## Contribute
* I am happy for any feedback! Create issues, discussions, ... feel free and involve!
* Send me a PR

## Contributors
EzShare-SdcardWifi-Downloader script by [Biorn1950](https://github.com/Biorn1950) --- https://github.com/Biorn1950/EzShare-SdcardWifi-Downloader

Software Licensing Information
------------------------------
DOCKER-OSCAR is released under the GNU GPL v3 License. Please see below for a note on giving correct attribution
in redistribution of derivatives.

It is built using Qt SDK (Open Source Edition), available from http://qt.io.

Redistribution of derivatives ( a note added by Mark Watins )
-----------------------------
Mark Watkins created this software to help lessen the exploitation of others. Seeing his work being used to exploit others
is incredibly un-motivational, and incredibly disrespectful of all the work he put into this project.

If you plan on reselling any derivatives of SleepyHead, I specifically request that you give due credit and
link back, mentioning clearly in your advertising material, software installer and about screens that your
derivative "is based on the free and open-source software SleepyHead,
developed and copyright by Mark Watkins (C) 2011-2018."

It is not enough to reference that your derivative "is based on GPL software".
