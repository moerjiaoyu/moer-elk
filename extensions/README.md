# 扩展组件

本目录包含一系列可选的扩展组件，可用于增强 Elastic Stack 的功能。这些扩展提供了与 Elastic Stack 的额外集成能力。

---

## 扩展组件列表

| 扩展 | 描述 | 必需用户 |
|------|------|----------|
| **Curator** | Elasticsearch 索引管理工具，用于自动化索引生命周期管理 | 无 |
| **Filebeat** | 轻量级日志收集器，监控日志文件并发送到 Elasticsearch/Logstash | `filebeat_internal`, `beats_system` |
| **Fleet** | Elastic Agent 的集中管理组件 | 无 |
| **Heartbeat** | 轻量级服务可用性监控守护进程，定期检查服务状态 | `heartbeat_internal`, `beats_system` |
| **Metricbeat** | 轻量级指标收集器，收集操作系统和服务的性能指标 | `metricbeat_internal`, `monitoring_internal`, `beats_system` |

---

## 启用扩展组件

### 通用启用方法

要启用任何扩展组件，只需在运行 Docker Compose 时附加对应的 Compose 文件：

```bash
docker compose -f docker-compose.yml -f extensions/<扩展名称>/<扩展名称>-compose.yml up
```

### 示例：同时启用多个扩展

```bash
docker compose \
  -f docker-compose.yml \
  -f extensions/filebeat/filebeat-compose.yml \
  -f extensions/metricbeat/metricbeat-compose.yml \
  up -d
```

---

## 扩展组件详细说明

### 1. Curator

**功能描述**：
Elasticsearch Curator 帮助您管理和清理 Elasticsearch 索引。它可以自动删除旧索引、优化索引、快照备份等。

**目录结构**：
```
extensions/curator/
├── config/
│   ├── curator.yml          # Curator 主配置文件
│   └── delete_log_files_curator.yml  # 示例操作配置
├── Dockerfile
├── README.md
└── curator-compose.yml
```

**启用命令**：
```bash
docker compose -f docker-compose.yml -f extensions/curator/curator-compose.yml up
```

**默认配置**：
- 每分钟执行一次 Curator 任务
- 示例配置演示如何删除旧日志文件

---

### 2. Filebeat

**功能描述**：
Filebeat 是一个轻量级的日志转发器，安装在服务器上作为代理，监控指定的日志文件或位置，收集日志事件，并将其转发到 Elasticsearch 或 Logstash 进行索引。

**必需用户**：
- `filebeat_internal` - Filebeat 连接 Elasticsearch 使用
- `beats_system` - Beats 存储监控信息使用

**目录结构**：
```
extensions/filebeat/
├── config/
│   └── filebeat.yml         # Filebeat 配置文件
├── Dockerfile
├── README.md
└── filebeat-compose.yml
```

**启用命令**：
```bash
docker compose -f docker-compose.yml -f extensions/filebeat/filebeat-compose.yml up
```

**配置说明**：
配置文件位于 `extensions/filebeat/config/filebeat.yml`，可根据需要修改输入源和输出配置。

---

### 3. Fleet Server

**功能描述**：
Fleet 提供了对 [Elastic Agents][fleet-doc] 的集中管理能力，通过 Kibana 提供的 API 和 Web UI 进行管理，Elasticsearch 作为通信层。Fleet Server 是允许 Elastic Agents 连接到 Fleet 的核心组件。

> **警告**
> 此扩展目前处于预览阶段，应视为**实验性**。预期 Fleet 设置会定期变化。

**目录结构**：
```
extensions/fleet/
├── Dockerfile
├── README.md
├── agent-apmserver-compose.yml  # APM Server 集成配置
└── fleet-compose.yml            # Fleet Server 配置
```

**启用命令**：
```bash
docker compose -f docker-compose.yml -f extensions/fleet/fleet-compose.yml up
```

**配置说明**：
Fleet Server 通过 Kibana 的 Fleet 管理 UI 或静态配置进行管理。默认配置在 `kibana/config/kibana.yml` 中定义。

---

### 4. Heartbeat

**功能描述**：
Heartbeat 是一个轻量级守护进程，定期检查服务状态并确定它们是否可用。它可以监控 HTTP、TCP、ICMP 等多种协议。

**必需用户**：
- `heartbeat_internal` - Heartbeat 连接 Elasticsearch 使用
- `beats_system` - Beats 存储监控信息使用

**目录结构**：
```
extensions/heartbeat/
├── config/
│   └── heartbeat.yml         # Heartbeat 配置文件
├── Dockerfile
├── README.md
└── heartbeat-compose.yml
```

**启用命令**：
```bash
docker compose -f docker-compose.yml -f extensions/heartbeat/heartbeat-compose.yml up
```

**配置说明**：
配置文件位于 `extensions/heartbeat/config/heartbeat.yml`，可配置监控检查点和输出目标。

---

### 5. Metricbeat

**功能描述**：
Metricbeat 是一个轻量级的指标收集器，可以安装在服务器上定期收集操作系统和运行服务的指标。Metricbeat 将收集到的指标发送到指定的输出（如 Elasticsearch 或 Logstash）。

**必需用户**：
- `metricbeat_internal` - Metricbeat 连接 Elasticsearch 使用
- `monitoring_internal` - 收集监控数据使用
- `beats_system` - Beats 存储监控信息使用

**目录结构**：
```
extensions/metricbeat/
├── config/
│   └── metricbeat.yml        # Metricbeat 配置文件
├── Dockerfile
├── README.md
└── metricbeat-compose.yml
```

**启用命令**：
```bash
docker compose -f docker-compose.yml -f extensions/metricbeat/metricbeat-compose.yml up
```

**配置说明**：
配置文件位于 `extensions/metricbeat/config/metricbeat.yml`，可配置收集的模块和输出目标。

---

## 用户配置说明

### 启用需要认证的扩展

某些扩展需要在 Elasticsearch 中创建特定用户并设置密码。这些用户需要在 `.env` 文件中配置密码：

```bash
# 在 .env 文件中取消注释并设置密码
FILEBEAT_INTERNAL_PASSWORD='your_password_here'
HEARTBEAT_INTERNAL_PASSWORD='your_password_here'
METRICBEAT_INTERNAL_PASSWORD='your_password_here'
MONITORING_INTERNAL_PASSWORD='your_password_here'
BEATS_SYSTEM_PASSWORD='your_password_here'
```

### 重新执行初始化

如果在初始启动时没有配置这些用户，可以重新运行 setup 容器来创建它们：

```bash
docker compose up setup
```

---

## 扩展组件配置文件位置

| 扩展 | 配置文件路径 |
|------|-------------|
| Curator | `extensions/curator/config/curator.yml` |
| Filebeat | `extensions/filebeat/config/filebeat.yml` |
| Heartbeat | `extensions/heartbeat/config/heartbeat.yml` |
| Metricbeat | `extensions/metricbeat/config/metricbeat.yml` |

---

## 官方文档链接

- [Curator 文档][curator-doc]
- [Filebeat 文档][filebeat-doc]
- [Fleet 文档][fleet-doc]
- [Heartbeat 文档][heartbeat-doc]
- [Metricbeat 文档][metricbeat-doc]

[curator-doc]: https://www.elastic.co/docs/reference/elasticsearch/curator
[filebeat-doc]: https://www.elastic.co/docs/reference/beats/filebeat
[fleet-doc]: https://www.elastic.co/docs/reference/fleet
[heartbeat-doc]: https://www.elastic.co/docs/reference/beats/heartbeat
[metricbeat-doc]: https://www.elastic.co/docs/reference/beats/metricbeat
