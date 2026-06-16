<div align="center">

# 🐋 Elastic Stack (MORE-ELK) on Docker

[![Elastic Stack Version](https://img.shields.io/badge/Elastic%20Stack-9.4.2-00bfb3?style=for-the-badge\&logo=elastic-stack)](https://www.elastic.co/blog/category/releases)
[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-v2.0+-0db7ed?style=for-the-badge\&logo=docker)](https://docs.docker.com/compose/)
[![License](https://img.shields.io/badge/License-MIT-blue?style=for-the-badge)](./LICENSE)

***

</div>

## 🌐 选择语言版本 / Select Language

<div align="center">

| 语言 / Language |                                         文档 / Documentation                                         |
| :-----------: | :------------------------------------------------------------------------------------------------: |
|    🇨🇳 中文    |       [![CN](https://img.shields.io/badge/Chinese-文档-blue?style=flat-square)](./README.CN.md)      |
|  🇬🇧 English | [![EN](https://img.shields.io/badge/English-Documentation-blue?style=flat-square)](./README.EN.md) |

</div>

***

## ⚡ 快速开始 / Quick Start

```bash
# 1. 初始化 Elasticsearch 用户和角色
docker compose up setup

# 2. 启动 ELK 集群
docker compose up -d
```

**访问地址 / Access:**

- **Kibana**: <http://localhost:5601>
- **Elasticsearch**: <http://localhost:9200>

***

## 📊 项目概述 / Project Overview

本项目使用 Docker 和 Docker Compose 快速部署 **Elastic Stack (MOER-ELK)**，提供完整的日志收集、存储、分析和可视化能力。

### 🔧 核心组件 / Core Components

|         组件        | 描述           |          端口         |
| :---------------: | ------------ | :-----------------: |
| **Elasticsearch** | 分布式搜索和分析引擎   |     9200 / 9300     |
|    **Logstash**   | 数据收集、处理和转发管道 | 5044 / 50000 / 9600 |
|     **Kibana**    | 数据可视化和分析平台   |         5601        |

### 🧩 扩展组件 / Extensions

|       扩展       | 描述       |
| :------------: | -------- |
|  **Filebeat**  | 轻量级日志收集器 |
| **Metricbeat** | 轻量级指标收集器 |
|  **Heartbeat** | 服务可用性监控  |
|    **Fleet**   | 统一代理管理   |
|   **Curator**  | 索引生命周期管理 |

***

## 🚀 功能特性 / Features

- ✅ **一键部署** - 使用 Docker Compose 快速启动完整的 ELK 集群
- ✅ **安全认证** - 内置用户认证和角色管理
- ✅ **数据持久化** - Elasticsearch 数据自动持久化
- ✅ **可扩展性** - 支持多种 Beats 扩展组件
- ✅ **多语言文档** - 提供中英文完整文档

***

## 📁 项目结构 / Project Structure

```
moer-elk/
├── elasticsearch/        # Elasticsearch 配置
├── kibana/              # Kibana 配置
├── logstash/            # Logstash 配置
├── setup/               # 初始化脚本
├── extensions/          # 扩展组件
├── .env                 # 环境变量配置
├── docker-compose.yml   # Docker Compose 配置
├── README.md            # 语言选择页面
├── README.CN.md         # 中文文档
└── README.EN.md         # 英文文档
```

***

<div align="center">

**Built with ❤️ for the Elastic Stack Community**

</div>

***

## 📜 License

MIT License - See [LICENSE](./LICENSE) for details
