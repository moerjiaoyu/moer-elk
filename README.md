# Elastic Stack (MOER-ELK) Docker 部署

[![Elastic Stack 版本](https://img.shields.io/badge/Elastic%20Stack-9.4.2-00bfb3?style=flat\&logo=elastic-stack)](https://www.elastic.co/blog/category/releases)
[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-v2.0+-0db7ed?style=flat\&logo=docker)](https://docs.docker.com/compose/)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat)](./LICENSE)

使用 Docker 和 Docker Compose 运行最新版本的 [Elastic Stack](https://www.elastic.co/elastic-stack/)。

该项目允许你利用 Elasticsearch 的搜索/聚合能力和 Kibana 的可视化功能来分析任何数据集。

基于 Elastic 官方 Docker 镜像构建：

- [Elasticsearch](https://github.com/elastic/elasticsearch/tree/main/distribution/docker)
- [Logstash](https://github.com/elastic/logstash/tree/main/docker)
- [Kibana](https://github.com/elastic/kibana/tree/main/src/dev/build/tasks/os_packages/docker_generator)

***

## 🌐 语言切换 / Language Switch

<div align="center">

| 语言 / Language |    文档 / Documentation    |
| :-----------: | :----------------------: |
|    🇨🇳 中文    |         **当前文档**         |
|  🇬🇧 English | [查看英文文档](./README.EN.md) |

</div>

***

## ⚡ 快速开始

```sh
docker compose up setup
```

```sh
docker compose up -d
```

***

![Animated demo](https://github.com/user-attachments/assets/501a340a-e6df-4934-90a2-6152b462c14a "Animated demo")

# 📖 设计理念

docker-elk 的主要目标是让 Elastic Stack 尽可能容易上手。它**不是生产环境部署的蓝图**，而是一个用于调整和探索的模板。

项目作者坚信良好的文档胜于复杂的自动化。项目的默认配置故意保持最小化和无偏见。初始设置不依赖任何外部依赖，使用尽可能少的脚本来启动和运行。

***

## 📋 目录

1. [环境要求](#环境要求)
   - [主机设置](#主机设置)
   - [Docker Desktop](#docker-desktop)
2. [使用方法](#使用方法)
   - [启动集群](#启动集群)
   - [初始设置](#初始设置)
   - [清理](#清理)
   - [版本选择](#版本选择)
3. [配置](#配置)
   - [Elasticsearch](#elasticsearch)
   - [Kibana](#kibana)
   - [Logstash](#logstash)
4. [扩展性](#扩展性)
5. [JVM 调优](#jvm-调优)

***

## 🛠️ 环境要求

### 主机设置

- [Docker Engine](https://docs.docker.com/get-started/get-docker/) 版本 **18.06.0** 或更高
- [Docker Compose](https://docs.docker.com/compose/install/) 版本 **2.0.0** 或更高
- 至少 1.5 GB 内存

> **注意**
> 特别是在 Linux 上，请确保你的用户具有与 Docker daemon 交互所需的 [权限](https://docs.docker.com/engine/install/linux-postinstall/)。

### 默认端口

| 端口    | 用途                   |
| ----- | -------------------- |
| 5044  | Logstash Beats 输入    |
| 50000 | Logstash TCP 输入      |
| 9600  | Logstash 监控 API      |
| 9200  | Elasticsearch HTTP   |
| 9300  | Elasticsearch TCP 传输 |
| 5601  | Kibana Web UI        |

***

## 🚀 使用方法

### 启动集群

```sh
# 克隆仓库
git clone https://gitee.com/moerjiaoyu/moer-elk.git

# 初始化用户和角色
docker compose up setup

# 启动集群（后台模式）
docker compose up -d
```

### 访问地址

| 服务            | 地址                      |
| ------------- | ----------------------- |
| Kibana        | <http://localhost:5601> |
| Elasticsearch | <http://localhost:9200> |

### 默认凭据

- 用户：**elastic**
- 密码：**changeme**

### 初始设置

#### 设置用户认证

默认密码不安全，建议重置：

```sh
# 重置 elastic 用户密码
docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user elastic

# 重置 logstash_internal 用户密码
docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user logstash_internal

# 重置 kibana_system 用户密码
docker compose exec elasticsearch bin/elasticsearch-reset-password --batch --user kibana_system
```

将生成的密码更新到 `.env` 文件中，然后重启相关服务：

```sh
docker compose up -d logstash kibana
```

### 注入数据

通过 TCP 端口 50000 发送日志数据：

```sh
cat /path/to/logfile.log | nc -q0 localhost 50000
```

### 清理

```sh
# 停止并删除所有容器和数据卷
docker compose --profile=setup down -v
```

### 版本选择

修改 `.env` 文件中的 `ELASTIC_VERSION` 值，然后重建镜像：

```sh
docker compose build
```

***

## ⚙️ 配置

### Elasticsearch

配置文件：[elasticsearch/config/elasticsearch.yml](./elasticsearch/config/elasticsearch.yml)

```yml
elasticsearch:
  environment:
    network.host: _non_loopback_
    cluster.name: my-cluster
```

### Kibana

配置文件：[kibana/config/kibana.yml](./kibana/config/kibana.yml)

```yml
kibana:
  environment:
    SERVER_NAME: kibana.example.org
```

### Logstash

配置文件：[logstash/config/logstash.yml](./logstash/config/logstash.yml)

```yml
logstash:
  environment:
    LOG_LEVEL: debug
```

***

## 🧩 扩展性

### 添加插件

1. 在对应的 `Dockerfile` 中添加 `RUN` 语句
2. 添加插件配置
3. 重建镜像：`docker compose build`

### 扩展组件

| 扩展             | 描述       |
| -------------- | -------- |
| **Filebeat**   | 轻量级日志收集器 |
| **Metricbeat** | 轻量级指标收集器 |
| **Heartbeat**  | 服务可用性监控  |
| **Fleet**      | 统一代理管理   |
| **Curator**    | 索引生命周期管理 |

***

## ☕ JVM 调优

### 内存配置

| 服务            | 环境变量           | 默认值               |
| ------------- | -------------- | ----------------- |
| Elasticsearch | ES\_JAVA\_OPTS | -Xms512m -Xmx512m |
| Logstash      | LS\_JAVA\_OPTS | -Xms256m -Xmx256m |

### 示例配置

```yml
logstash:
  environment:
    LS_JAVA_OPTS: -Xms1g -Xmx1g
```

***

## 📁 项目结构

```
moer-elk/
├── elasticsearch/          # Elasticsearch 配置
│   └── config/
│       └── elasticsearch.yml
├── kibana/                 # Kibana 配置
│   └── config/
│       └── kibana.yml
├── logstash/               # Logstash 配置
│   ├── config/
│   │   └── logstash.yml
│   └── pipeline/
│       └── logstash.conf
├── setup/                  # 初始化脚本
│   ├── roles/
│   └── entrypoint.sh
├── extensions/             # 扩展组件
├── .env                    # 环境变量
├── docker-compose.yml      # Docker Compose 配置
└── README.md               # 项目文档
```

***

## 📜 许可证

本项目基于 MIT 许可证。有关详细信息，请参阅 [LICENSE](LICENSE) 文件。

***

