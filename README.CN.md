# Elastic Stack (ELK) Docker 部署

[![Elastic Stack 版本](https://img.shields.io/badge/Elastic%20Stack-9.4.2-00bfb3?style=flat&logo=elastic-stack)](https://www.elastic.co/blog/category/releases)

使用 Docker 和 Docker Compose 运行最新版本的 [Elastic Stack][elk-stack]。

该项目允许你利用 Elasticsearch 的搜索/聚合能力和 Kibana 的可视化功能来分析任何数据集。

基于 Elastic 官方 Docker 镜像构建：

* [Elasticsearch](https://github.com/elastic/elasticsearch/tree/main/distribution/docker)
* [Logstash](https://github.com/elastic/logstash/tree/main/docker)
* [Kibana](https://github.com/elastic/kibana/tree/main/src/dev/build/tasks/os_packages/docker_generator)

---

## 快速开始

```sh
docker compose up setup
```

```sh
docker compose up
```

---

## 设计理念

docker-elk 的主要目标是让 Elastic Stack 尽可能容易上手。它**不是生产环境部署的蓝图**，而是一个用于调整和探索的模板。

项目作者坚信良好的文档胜于复杂的自动化。项目的默认配置故意保持最小化和无偏见。初始设置不依赖任何外部依赖，使用尽可能少的脚本来启动和运行。

---

## 目录

1. [环境要求](#环境要求)
   * [主机设置](#主机设置)
   * [Docker Desktop](#docker-desktop)
     * [Windows](#windows)
     * [macOS](#macos)
2. [使用方法](#使用方法)
   * [启动集群](#启动集群)
   * [初始设置](#初始设置)
     * [设置用户认证](#设置用户认证)
     * [注入数据](#注入数据)
   * [清理](#清理)
   * [版本选择](#版本选择)
3. [配置](#配置)
   * [如何配置 Elasticsearch](#如何配置-elasticsearch)
   * [如何配置 Kibana](#如何配置-kibana)
   * [如何配置 Logstash](#如何配置-logstash)
   * [如何禁用付费功能](#如何禁用付费功能)
   * [如何扩展 Elasticsearch 集群](#如何扩展-elasticsearch-集群)
   * [如何重新执行设置](#如何重新执行设置)
   * [如何以编程方式重置密码](#如何以编程方式重置密码)
4. [扩展性](#扩展性)
   * [如何添加插件](#如何添加插件)
   * [如何启用提供的扩展](#如何启用提供的扩展)
5. [JVM 调优](#jvm-调优)
   * [如何指定服务使用的内存量](#如何指定服务使用的内存量)
   * [如何启用远程 JMX 连接](#如何启用远程-jmx-连接)

---

## 环境要求

### 主机设置

* [Docker Engine][docker-install] 版本 **18.06.0** 或更高
* [Docker Compose][compose-install] 版本 **2.0.0** 或更高
* 至少 1.5 GB 内存

> **注意**
> 特别是在 Linux 上，请确保你的用户具有与 Docker daemon 交互所需的 [权限][linux-postinstall]。

默认情况下，集群暴露以下端口：

| 端口 | 用途 |
|------|------|
| 5044 | Logstash Beats 输入 |
| 50000 | Logstash TCP 输入 |
| 9600 | Logstash 监控 API |
| 9200 | Elasticsearch HTTP |
| 9300 | Elasticsearch TCP 传输 |
| 5601 | Kibana Web UI |

> **警告**
> Elasticsearch 的 [bootstrap checks][bootstrap-checks] 被故意禁用，以便在开发环境中轻松设置 Elastic Stack。对于生产环境设置，我们建议用户根据 Elasticsearch 文档中的说明设置主机：[重要系统配置][es-sys-config]。

### Docker Desktop

#### Windows

如果你使用 Docker Desktop for Windows 的传统 Hyper-V 模式，请确保为 `C:` 驱动器启用了 [文件共享][desktop-filesharing]。

#### macOS

Docker Desktop for Mac 的默认配置只允许从 `/Users/`、`/Volume/`、`/private/`、`/tmp` 和 `/var/folders` 挂载文件。确保仓库克隆在这些位置之一，或者按照 [文档][desktop-filesharing] 的说明添加更多位置。

---

## 使用方法

> **警告**
> 每当你切换分支或更新现有集群的 [版本](#版本选择) 时，必须使用 `docker compose build` 重建集群镜像。

### 启动集群

使用以下命令将此仓库克隆到将运行集群的 Docker 主机上：

```sh
git clone https://gitee.com/your-username/moer-elk.git
```

然后，通过执行以下命令初始化 docker-elk 所需的 Elasticsearch 用户和组：

```sh
docker compose up setup
```

（可选但强烈推荐）使用以下命令为 Kibana 生成加密密钥，并将其输出复制到 Kibana 配置文件（`kibana/config/kibana.yml`）：

```sh
docker compose up kibana-genkeys
```

如果一切顺利且设置完成没有错误，启动其他集群组件：

```sh
docker compose up
```

> **注意**
> 你也可以通过在上述命令后附加 `-d` 标志在后台（分离模式）运行所有服务。

等待 Kibana 初始化约一分钟，然后通过在 Web 浏览器中打开 <http://localhost:5601> 访问 Kibana Web UI，并使用以下（默认）凭据登录：

* 用户：*elastic*
* 密码：*changeme*

> **注意**
> 在初始启动时，`elastic`、`logstash_internal` 和 `kibana_system` Elasticsearch 用户使用 [`.env`](.env) 文件中定义的密码值（默认值为 "changeme"）进行初始化。第一个是 [内置超级用户][builtin-users]，另外两个分别由 Kibana 和 Logstash 用于与 Elasticsearch 通信。此任务仅在集群的*初始*启动期间执行。要在用户初始化*后*更改密码，请参考下一节中的说明。

### 初始设置

#### 设置用户认证

> **注意**
> 参考 [Elasticsearch 中的安全设置][es-security] 来禁用认证。

> **警告**
> 从 Elastic v8.0.0 开始，不再可能使用引导的特权 `elastic` 用户运行 Kibana。

为所有上述用户设置的默认 "changeme" 密码**不安全**。为了提高安全性，我们将所有上述 Elasticsearch 用户的密码重置为随机密钥。

1. 重置默认用户的密码

    以下命令重置 `elastic`、`logstash_internal` 和 `kibana_system` 用户的密码。请记下这些密码。

    ```sh
    docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user elastic
    ```

    ```sh
    docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user logstash_internal
    ```

    ```sh
    docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user kibana_system
    ```

    如果需要（例如，如果你想通过 Beats 和其他组件 [收集监控信息][ls-monitoring]），随时可以对其余的 [内置用户][builtin-users] 重复此操作。

2. 在配置文件中替换用户名和密码

    使用上一步生成的密码替换 `.env` 文件中 `elastic` 用户的密码。它的值不被任何核心组件使用，但 [扩展](#如何启用提供的扩展) 使用它来连接到 Elasticsearch。

    > **注意**
    > 如果你不打算使用任何提供的 [扩展](#如何启用提供的扩展)，或者更愿意创建自己的角色和用户来认证这些服务，在集群初始化后完全安全地从 `.env` 文件中删除 `ELASTIC_PASSWORD` 条目。

    使用上一步生成的密码替换 `.env` 文件中 `logstash_internal` 用户的密码。其值在 Logstash 管道文件（`logstash/pipeline/logstash.conf`）中引用。

    使用上一步生成的密码替换 `.env` 文件中 `kibana_system` 用户的密码。其值在 Kibana 配置文件（`kibana/config/kibana.yml`）中引用。

    有关这些配置文件的更多信息，请参见下面的 [配置](#配置) 部分。

3. 重启 Logstash 和 Kibana 以使用新密码重新连接到 Elasticsearch

    ```sh
    docker compose up -d logstash kibana
    ```

> **注意**
> 在 [保护 Elastic Stack][sec-cluster] 了解更多关于 Elastic Stack 安全性的信息。

#### 注入数据

通过在 Web 浏览器中打开 <http://localhost:5601> 启动 Kibana Web UI，并使用以下凭据登录：

* 用户：*elastic*
* 密码：*\<你的生成的 elastic 密码\>*

现在集群已完全配置，你可以继续注入一些日志条目。

附带的 Logstash 配置允许你通过 TCP 端口 50000 发送数据。例如，你可以使用以下命令之一（取决于你安装的 `nc` (Netcat) 版本）通过 Logstash 将日志文件 `/path/to/logfile.log` 的内容摄入 Elasticsearch：

```sh
# 执行 `nc -h` 确定你的 `nc` 版本

cat /path/to/logfile.log | nc -q0 localhost 50000          # BSD 版本
cat /path/to/logfile.log | nc -c localhost 50000           # GNU 版本
cat /path/to/logfile.log | nc --send-only localhost 50000  # nmap 版本
```

你也可以加载 Kibana 安装提供的示例数据。

### 清理

Elasticsearch 数据默认持久化在卷中。

要完全关闭集群并删除所有持久化数据，请使用以下 Docker Compose 命令：

```sh
docker compose --profile=setup down -v
```

### 版本选择

此仓库与 Elastic Stack 的最新版本保持一致。`main` 分支跟踪当前的主要版本（9.x）。

要使用不同版本的核心 Elastic 组件，只需更改 [`.env`](.env) 文件中的版本号。如果你正在升级现有集群，请记得使用 `docker compose build` 命令重建所有容器镜像。

> **重要**
> 在执行集群升级之前，请始终关注每个组件的 [官方升级说明][upgrade]。

旧版本也在单独的分支上支持：

* [`release-8.x`](https://gitee.com/your-username/moer-elk/tree/release-8.x): 8.x 系列
* [`release-7.x`](https://gitee.com/your-username/moer-elk/tree/release-7.x): 7.x 系列（已终止支持）
* [`release-6.x`](https://gitee.com/your-username/moer-elk/tree/release-6.x): 6.x 系列（已终止支持）
* [`release-5.x`](https://gitee.com/your-username/moer-elk/tree/release-5.x): 5.x 系列（已终止支持）

---

## 配置

> **重要**
> 配置不会动态重新加载，任何配置更改后都需要重启各个组件。

### 如何配置 Elasticsearch

Elasticsearch 配置存储在 [`elasticsearch/config/elasticsearch.yml`][config-es] 中。

你也可以通过在 Compose 文件中设置环境变量来指定要覆盖的选项：

```yml
elasticsearch:
  environment:
    network.host: _non_loopback_
    cluster.name: my-cluster
```

有关如何在 Docker 容器中配置 Elasticsearch 的更多详细信息，请参考以下文档页面：[使用 Docker 安装 Elasticsearch][es-docker]。

### 如何配置 Kibana

Kibana 默认配置存储在 [`kibana/config/kibana.yml`][config-kbn] 中。

你也可以通过在 Compose 文件中设置环境变量来指定要覆盖的选项：

```yml
kibana:
  environment:
    SERVER_NAME: kibana.example.org
```

有关如何在 Docker 容器中配置 Kibana 的更多详细信息，请参考以下文档页面：[使用 Docker 安装 Kibana][kbn-docker]。

### 如何配置 Logstash

Logstash 配置存储在 [`logstash/config/logstash.yml`][config-ls] 中。

你也可以通过在 Compose 文件中设置环境变量来指定要覆盖的选项：

```yml
logstash:
  environment:
    LOG_LEVEL: debug
```

有关如何在 Docker 容器中配置 Logstash 的更多详细信息，请参考以下文档页面：[为 Docker 配置 Logstash][ls-docker]。

### 如何禁用付费功能

你可以在试用期到期前取消正在进行的试用（从而恢复到基本许可证），可以从 Kibana 的 [许可证管理][license-mngmt] 面板，或使用 Elasticsearch 的 `start_basic` [许可证 API][license-apis]。请注意，如果在试用期到期前未将许可证切换到 `basic` 或升级，则第二种选项是恢复对 Kibana 访问的唯一方法。

通过将 Elasticsearch 的 `xpack.license.self_generated.type` 设置的值从 `trial` 更改为 `basic`（请参阅 [许可证设置][license-settings]）来更改许可证类型**仅在初始设置之前**有效。启动试用后，必须使用第一段中描述的两种方法之一确认从 `trial` 到 `basic` 的功能损失。

### 如何扩展 Elasticsearch 集群

请按照 Wiki 中的说明操作：[扩展 Elasticsearch](https://gitee.com/your-username/moer-elk/wiki/Elasticsearch-cluster)

### 如何重新执行设置

要再次运行设置容器并重新初始化 `.env` 文件中定义了密码的所有用户，只需再次 "up" `setup` Compose 服务：

```console
$ docker compose up setup
 ⠿ Container docker-elk-elasticsearch-1  Running
 ⠿ Container docker-elk-setup-1          Created
Attaching to docker-elk-setup-1
...
docker-elk-setup-1  | [+] User 'monitoring_internal'
docker-elk-setup-1  |    ⠿ User does not exist, creating
docker-elk-setup-1  | [+] User 'beats_system'
docker-elk-setup-1  |    ⠿ User exists, setting password
docker-elk-setup-1 exited with code 0
```

### 如何以编程方式重置密码

如果由于任何原因你无法使用 Kibana 更改用户（包括 [内置用户][builtin-users]）的密码，你可以改用 Elasticsearch API 并达到相同的结果。

在下面的示例中，我们重置 `elastic` 用户的密码（注意 URL 中的 "/user/elastic"）：

```sh
curl -XPOST -D- 'http://localhost:9200/_security/user/elastic/_password' \
    -H 'Content-Type: application/json' \
    -u elastic:<your current elastic password> \
    -d '{"password" : "<your new password>"}'
```

---

## 扩展性

### 如何添加插件

要向任何 ELK 组件添加插件，你必须：

1. 在相应的 `Dockerfile` 中添加 `RUN` 语句（例如 `RUN logstash-plugin install logstash-filter-json`）
2. 将相关的插件代码配置添加到服务配置中（例如 Logstash 输入/输出）
3. 使用 `docker compose build` 命令重建镜像

### 如何启用提供的扩展

[`extensions`](extensions) 目录中提供了一些扩展。这些扩展提供了不属于标准 Elastic Stack 的功能，但可用于通过额外的集成来丰富它。

这些扩展的文档在每个单独的子目录中按扩展提供。其中一些需要对默认 ELK 配置进行手动更改。

目前可用的扩展：

| 扩展 | 描述 |
|------|------|
| **Curator** | 用于管理 Elasticsearch 索引的工具 |
| **Filebeat** | 轻量级日志收集器 |
| **Fleet** | 统一的代理管理 |
| **Heartbeat** | 监控服务可用性 |
| **Metricbeat** | 轻量级指标收集器 |

---

## JVM 调优

### 如何指定服务使用的内存量

Elasticsearch 和 Logstash 的启动脚本可以从环境变量的值附加额外的 JVM 选项，允许用户调整每个组件可以使用的内存量：

| 服务 | 环境变量 |
|------|----------|
| Elasticsearch | ES_JAVA_OPTS |
| Logstash | LS_JAVA_OPTS |

为了适应内存稀缺的环境（Docker Desktop for Mac 默认只有 2 GB），`docker-compose.yml` 文件中默认将堆大小分配限制为 Elasticsearch 512 MB 和 Logstash 256 MB。如果你想覆盖默认的 JVM 配置，请编辑 `docker-compose.yml` 文件中的匹配环境变量。

例如，要增加 Logstash 的最大 JVM 堆大小：

```yml
logstash:
  environment:
    LS_JAVA_OPTS: -Xms1g -Xmx1g
```

当未设置这些选项时：

* Elasticsearch 以自动确定的 JVM 堆大小启动。
* Logstash 以固定的 1 GB JVM 堆大小启动。

### 如何启用远程 JMX 连接

对于 Java 堆内存（见上文），你可以指定 JVM 选项来启用 JMX 并将 JMX 端口映射到 Docker 主机上。

使用以下内容更新 `{ES,LS}_JAVA_OPTS` 环境变量（我已将 JMX 服务映射在端口 18080 上，你可以更改它）。不要忘记使用 Docker 主机的 IP 地址更新 `-Djava.rmi.server.hostname` 选项（替换 **DOCKER_HOST_IP**）：

```yml
logstash:
  environment:
    LS_JAVA_OPTS: -Dcom.sun.management.jmxremote -Dcom.sun.management.jmxremote.ssl=false -Dcom.sun.management.jmxremote.authenticate=false -Dcom.sun.management.jmxremote.port=18080 -Dcom.sun.management.jmxremote.rmi.port=18080 -Djava.rmi.server.hostname=DOCKER_HOST_IP -Dcom.sun.management.jmxremote.local.only=false
```

---

## 项目结构

```
moer-elk/
├── elasticsearch/          # Elasticsearch 配置和 Dockerfile
│   └── config/
│       └── elasticsearch.yml
├── kibana/                 # Kibana 配置和 Dockerfile
│   └── config/
│       └── kibana.yml
├── logstash/               # Logstash 配置和 Dockerfile
│   ├── config/
│   │   └── logstash.yml
│   └── pipeline/
│       └── logstash.conf
├── setup/                  # 初始化设置服务
│   ├── roles/              # Elasticsearch 角色定义
│   └── entrypoint.sh
├── extensions/             # 扩展组件
│   ├── curator/            # Curator 扩展
│   ├── filebeat/           # Filebeat 扩展
│   ├── fleet/              # Fleet 扩展
│   ├── heartbeat/          # Heartbeat 扩展
│   └── metricbeat/         # Metricbeat 扩展
├── .env                    # 环境变量配置
├── docker-compose.yml      # Docker Compose 配置
├── README.md               # 英文文档
└── README.CN.md            # 中文文档（本文件）
```

---

## 许可证

本项目基于 MIT 许可证。有关详细信息，请参阅 [LICENSE](LICENSE) 文件。

---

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
