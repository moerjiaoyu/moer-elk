# Elastic stack (ELK) on Docker

[![Elastic Stack version](https://img.shields.io/badge/Elastic%20Stack-9.4.2-00bfb3?style=flat&logo=elastic-stack)](https://www.elastic.co/blog/category/releases)
[![Build Status](https://github.com/deviantony/docker-elk/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/deviantony/docker-elk/actions/workflows/ci.yml?query=branch%3Amain)

Run the latest version of the [Elastic stack][elk-stack] with Docker and Docker Compose.

It gives you the ability to analyze any data set by using the searching/aggregation capabilities of Elasticsearch and
the visualization power of Kibana.

Based on the [official Docker images][elastic-docker] from Elastic:

* [Elasticsearch](https://github.com/elastic/elasticsearch/tree/main/distribution/docker)
* [Logstash](https://github.com/elastic/logstash/tree/main/docker)
* [Kibana](https://github.com/elastic/kibana/tree/main/src/dev/build/tasks/os_packages/docker_generator)

---

## 🌐 Language Switch / 语言切换

<div align="center">

| Language / 语言 | Documentation / 文档 |
|:--------------:|:------------------:|
| 🇨🇳 Chinese | [View Chinese Documentation](./README.md) |
| 🇬🇧 English | **Current Document** |

</div>

---

## tl;dr

```sh
docker compose up setup
```

```sh
docker compose up
```

---

## Philosophy

The main goal of docker-elk is to make the Elastic stack as easy as possible to get into. It is **not a blueprint for a
production-ready deployment**, but rather a _template_ that promotes tweaking and exploration.

The authors believe in good documentation over elaborate automation. The project's default configuration is purposely
minimal and unopinionated. The initial setup does not rely on any external dependency, and uses as little scripting as
necessary to get things up and running.

---

## Contents

1. [Requirements](#requirements)
   * [Host setup](#host-setup)
   * [Docker Desktop](#docker-desktop)
     * [Windows](#windows)
     * [macOS](#macos)
2. [Usage](#usage)
   * [Bringing up the stack](#bringing-up-the-stack)
   * [Initial setup](#initial-setup)
     * [Setting up user authentication](#setting-up-user-authentication)
     * [Injecting data](#injecting-data)
   * [Cleanup](#cleanup)
   * [Version selection](#version-selection)
3. [Configuration](#configuration)
   * [How to configure Elasticsearch](#how-to-configure-elasticsearch)
   * [How to configure Kibana](#how-to-configure-kibana)
   * [How to configure Logstash](#how-to-configure-logstash)
   * [How to disable paid features](#how-to-disable-paid-features)
   * [How to scale out the Elasticsearch cluster](#how-to-scale-out-the-elasticsearch-cluster)
   * [How to re-execute the setup](#how-to-re-execute-the-setup)
   * [How to reset a password programmatically](#how-to-reset-a-password-programmatically)
4. [Extensibility](#extensibility)
   * [How to add plugins](#how-to-add-plugins)
   * [How to enable the provided extensions](#how-to-enable-the-provided-extensions)
5. [JVM tuning](#jvm-tuning)
   * [How to specify the amount of memory used by a service](#how-to-specify-the-amount-of-memory-used-by-a-service)
   * [How to enable a remote JMX connection to a service](#how-to-enable-a-remote-jmx-connection-to-a-service)

## Requirements

### Host setup

* [Docker Engine][docker-install] version **18.06.0** or newer
* [Docker Compose][compose-install] version **2.0.0** or newer
* 1.5 GB of RAM

> [!NOTE]
> Especially on Linux, make sure your user has the [required permissions][linux-postinstall] to interact with the Docker
> daemon.

By default, the stack exposes the following ports:

* 5044: Logstash Beats input
* 50000: Logstash TCP input
* 9600: Logstash monitoring API
* 9200: Elasticsearch HTTP
* 9300: Elasticsearch TCP transport
* 5601: Kibana

> [!WARNING]
> Elasticsearch's [bootstrap checks][bootstrap-checks] were purposely disabled to facilitate the setup of the Elastic
> stack in development environments. For production setups, we recommend users to set up their host according to the
> instructions from the Elasticsearch documentation: [Important System Configuration][es-sys-config].

### Docker Desktop

#### Windows

If you are using the legacy Hyper-V mode of _Docker Desktop for Windows_, ensure that [File
Sharing][desktop-filesharing] is enabled for the `C:` drive.

#### macOS

The default configuration of _Docker Desktop for Mac_ allows mounting files from `/Users/`, `/Volume/`, `/private/`,
`/tmp` and `/var/folders` exclusively. Make sure the repository is cloned in one of those locations or follow the
instructions from the [documentation][desktop-filesharing] to add more locations.

## Usage

> [!WARNING]
> You must rebuild the stack images with `docker compose build` whenever you switch branch or update the
> [version](#version-selection) of an already existing stack.

### Bringing up the stack

Clone this repository onto the Docker host that will run the stack:

```sh
git clone https://gitee.com/your-username/moer-elk.git
```

Then, initialize the Elasticsearch users and groups required by docker-elk:

```sh
docker compose up setup
```

Optionally (but highly recommended), generate encryption keys for Kibana:

```sh
docker compose up kibana-genkeys
```

Copy the output to the Kibana configuration file (`kibana/config/kibana.yml`).

If everything went well, start the other stack components:

```sh
docker compose up
```

> [!NOTE]
> You can also run all services in the background (detached mode) by appending the `-d` flag.

Give Kibana about a minute to initialize, then access the Kibana web UI at <http://localhost:5601> using the default
credentials:

* user: *elastic*
* password: *changeme*

> [!NOTE]
> Upon initial startup, the `elastic`, `logstash_internal` and `kibana_system` users are initialized with passwords
> defined in the [`.env`](.env) file ("changeme" by default). This task is only performed during the initial startup.

### Initial setup

#### Setting up user authentication

> [!NOTE]
> Refer to [Security settings in Elasticsearch][es-security] to disable authentication.

> [!WARNING]
> Starting with Elastic v8.0.0, it is no longer possible to run Kibana using the bootstrapped privileged `elastic` user.

The default "changeme" password is **unsecure**. Reset passwords to random secrets:

1. Reset passwords for default users:

    ```sh
    docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user elastic
    ```

    ```sh
    docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user logstash_internal
    ```

    ```sh
    docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user kibana_system
    ```

2. Replace passwords in configuration files:

    * Replace `ELASTIC_PASSWORD` in `.env`
    * Replace `LOGSTASH_INTERNAL_PASSWORD` in `.env`
    * Replace `KIBANA_SYSTEM_PASSWORD` in `.env`

3. Restart Logstash and Kibana:

    ```sh
    docker compose up -d logstash kibana
    ```

#### Injecting data

Access Kibana at <http://localhost:5601> with your generated `elastic` password.

Send data over TCP port 50000 via Logstash:

```sh
cat /path/to/logfile.log | nc -q0 localhost 50000          # BSD
cat /path/to/logfile.log | nc -c localhost 50000           # GNU
cat /path/to/logfile.log | nc --send-only localhost 50000  # nmap
```

You can also load sample data provided by Kibana.

### Cleanup

To shutdown the stack and remove all persisted data:

```sh
docker compose --profile=setup down -v
```

### Version selection

This repository stays aligned with the latest Elastic stack version. The `main` branch tracks version 9.x.

To use a different version, change the version number in the [`.env`](.env) file and rebuild images:

```sh
docker compose build
```

> [!IMPORTANT]
> Always follow the [official upgrade instructions][upgrade] before performing a stack upgrade.

## Configuration

> [!IMPORTANT]
> Configuration is not dynamically reloaded, restart components after any change.

### How to configure Elasticsearch

Configuration is stored in [`elasticsearch/config/elasticsearch.yml`][config-es].

Override options via environment variables:

```yml
elasticsearch:
  environment:
    network.host: _non_loopback_
    cluster.name: my-cluster
```

Refer to [Install Elasticsearch with Docker][es-docker] for more details.

### How to configure Kibana

Configuration is stored in [`kibana/config/kibana.yml`][config-kbn].

Override options via environment variables:

```yml
kibana:
  environment:
    SERVER_NAME: kibana.example.org
```

Refer to [Install Kibana with Docker][kbn-docker] for more details.

### How to configure Logstash

Configuration is stored in [`logstash/config/logstash.yml`][config-ls].

Override options via environment variables:

```yml
logstash:
  environment:
    LOG_LEVEL: debug
```

Refer to [Configuring Logstash for Docker][ls-docker] for more details.

### How to disable paid features

You can revert to a basic license from the [License Management][license-mngmt] panel in Kibana, or using the
`start_basic` [Licensing API][license-apis].

### How to scale out the Elasticsearch cluster

Follow the instructions from the Wiki: [Scaling out Elasticsearch](https://gitee.com/your-username/moer-elk/wiki/Elasticsearch-cluster)

### How to re-execute the setup

Run the setup container again:

```sh
docker compose up setup
```

### How to reset a password programmatically

Use the Elasticsearch API to reset passwords:

```sh
curl -XPOST -D- 'http://localhost:9200/_security/user/elastic/_password' \
    -H 'Content-Type: application/json' \
    -u elastic:<your current elastic password> \
    -d '{"password" : "<your new password>"}'
```

## Extensibility

### How to add plugins

To add plugins to any ELK component:

1. Add a `RUN` statement to the corresponding `Dockerfile`
2. Add the plugin configuration to the service configuration
3. Rebuild the images: `docker compose build`

### How to enable the provided extensions

Extensions are available in the [`extensions`](extensions) directory:

| Extension | Description |
|-----------|-------------|
| **Curator** | Index management tool for Elasticsearch |
| **Filebeat** | Lightweight log shipper |
| **Fleet** | Unified agent management |
| **Heartbeat** | Service availability monitoring |
| **Metricbeat** | Lightweight metrics shipper |

## JVM tuning

### How to specify the amount of memory used by a service

| Service | Environment variable |
|---------|----------------------|
| Elasticsearch | ES_JAVA_OPTS |
| Logstash | LS_JAVA_OPTS |

Example for Logstash:

```yml
logstash:
  environment:
    LS_JAVA_OPTS: -Xms1g -Xmx1g
```

### How to enable a remote JMX connection

Update the `{ES,LS}_JAVA_OPTS` environment variable:

```yml
logstash:
  environment:
    LS_JAVA_OPTS: -Dcom.sun.management.jmxremote -Dcom.sun.management.jmxremote.ssl=false -Dcom.sun.management.jmxremote.authenticate=false -Dcom.sun.management.jmxremote.port=18080 -Dcom.sun.management.jmxremote.rmi.port=18080 -Djava.rmi.server.hostname=DOCKER_HOST_IP -Dcom.sun.management.jmxremote.local.only=false
```

## Project Structure

```
moer-elk/
├── elasticsearch/          # Elasticsearch configuration and Dockerfile
│   └── config/
│       └── elasticsearch.yml
├── kibana/                 # Kibana configuration and Dockerfile
│   └── config/
│       └── kibana.yml
├── logstash/               # Logstash configuration and Dockerfile
│   ├── config/
│   │   └── logstash.yml
│   └── pipeline/
│       └── logstash.conf
├── setup/                  # Initial setup service
│   ├── roles/              # Elasticsearch role definitions
│   └── entrypoint.sh
├── extensions/             # Extension components
│   ├── curator/            # Curator extension
│   ├── filebeat/           # Filebeat extension
│   ├── fleet/              # Fleet extension
│   ├── heartbeat/          # Heartbeat extension
│   └── metricbeat/         # Metricbeat extension
├── .env                    # Environment variables
├── docker-compose.yml      # Docker Compose configuration
├── README.md               # Version selector
├── README.EN.md            # English documentation
└── README.CN.md            # Chinese documentation
```

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

[elk-stack]: https://www.elastic.co/elastic-stack/
[elastic-docker]: https://www.docker.elastic.co/
[subscriptions]: https://www.elastic.co/subscriptions
[es-security]: https://www.elastic.co/docs/reference/elasticsearch/configuration-reference/security-settings
[license-settings]: https://www.elastic.co/docs/reference/elasticsearch/configuration-reference/license-settings
[license-mngmt]: https://www.elastic.co/docs/deploy-manage/license/manage-your-license-in-self-managed-cluster
[license-apis]: https://www.elastic.co/docs/api/doc/elasticsearch/group/endpoint-license

[docker-install]: https://docs.docker.com/get-started/get-docker/
[compose-install]: https://docs.docker.com/compose/install/
[linux-postinstall]: https://docs.docker.com/engine/install/linux-postinstall/
[desktop-filesharing]: https://docs.docker.com/desktop/settings-and-maintenance/settings/#file-sharing

[bootstrap-checks]: https://www.elastic.co/docs/deploy-manage/deploy/self-managed/bootstrap-checks
[es-sys-config]: https://www.elastic.co/docs/deploy-manage/deploy/self-managed/important-system-configuration
[es-heap]: https://www.elastic.co/docs/deploy-manage/deploy/self-managed/important-settings-configuration#heap-size-settings

[builtin-users]: https://www.elastic.co/docs/deploy-manage/users-roles/cluster-or-deployment-auth/built-in-users
[ls-monitoring]: https://www.elastic.co/docs/reference/logstash/monitoring-with-metricbeat
[sec-cluster]: https://www.elastic.co/docs/deploy-manage/security#cluster-or-deployment-security-features

[config-es]: ./elasticsearch/config/elasticsearch.yml
[config-kbn]: ./kibana/config/kibana.yml
[config-ls]: ./logstash/config/logstash.yml

[es-docker]: https://www.elastic.co/docs/deploy-manage/deploy/self-managed/install-elasticsearch-with-docker
[kbn-docker]: https://www.elastic.co/docs/deploy-manage/deploy/self-managed/install-kibana-with-docker
[ls-docker]: https://www.elastic.co/docs/reference/logstash/docker-config

[upgrade]: https://www.elastic.co/docs/deploy-manage/upgrade/deployment-or-cluster/self-managed
