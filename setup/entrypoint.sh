#!/usr/bin/env bash
# ============================================
# Elasticsearch Setup Entrypoint Script
# 负责初始化 Elasticsearch 用户和角色
# ============================================

set -eu
set -o pipefail

# 加载工具函数库
source "${BASH_SOURCE[0]%/*}"/lib.sh


# --------------------------------------------------------
# 用户配置声明
# --------------------------------------------------------

# 用户密码映射表
# 格式: [用户名]=密码
declare -A users_passwords
users_passwords=(
	[logstash_internal]="${LOGSTASH_INTERNAL_PASSWORD:-}"
	[kibana_system]="${KIBANA_SYSTEM_PASSWORD:-}"
	[metricbeat_internal]="${METRICBEAT_INTERNAL_PASSWORD:-}"
	[filebeat_internal]="${FILEBEAT_INTERNAL_PASSWORD:-}"
	[heartbeat_internal]="${HEARTBEAT_INTERNAL_PASSWORD:-}"
	[monitoring_internal]="${MONITORING_INTERNAL_PASSWORD:-}"
	[beats_system]="${BEATS_SYSTEM_PASSWORD:-}"
)

# 用户角色映射表
# 格式: [用户名]=角色名
declare -A users_roles
users_roles=(
	[logstash_internal]='logstash_writer'
	[metricbeat_internal]='metricbeat_writer'
	[filebeat_internal]='filebeat_writer'
	[heartbeat_internal]='heartbeat_writer'
	[monitoring_internal]='remote_monitoring_collector'
)

# --------------------------------------------------------
# 角色配置声明
# --------------------------------------------------------

# 角色配置文件映射表
# 格式: [角色名]=配置文件名
declare -A roles_files
roles_files=(
	[logstash_writer]='logstash_writer.json'
	[metricbeat_writer]='metricbeat_writer.json'
	[filebeat_writer]='filebeat_writer.json'
	[heartbeat_writer]='heartbeat_writer.json'
)

# --------------------------------------------------------
# 主执行流程
# --------------------------------------------------------

log '等待 Elasticsearch 服务启动... (这可能需要几分钟)'

declare -i exit_code=0
wait_for_elasticsearch || exit_code=$?

if ((exit_code)); then
	case $exit_code in
		6)
			suberr '无法解析主机地址，请检查 Elasticsearch 是否正在运行？'
			;;
		7)
			suberr '连接主机失败，请检查 Elasticsearch 是否健康？'
			;;
		28)
			suberr '连接超时，请检查 Elasticsearch 是否健康？'
			;;
		*)
			suberr "连接 Elasticsearch 失败，退出码: ${exit_code}"
			;;
	esac

	exit $exit_code
fi

sublog 'Elasticsearch 服务已启动'

log '等待内置用户初始化完成...'

wait_for_builtin_users || exit_code=$?

if ((exit_code)); then
	suberr '等待内置用户初始化超时'
	exit $exit_code
fi

sublog '内置用户已初始化完成'

# --------------------------------------------------------
# 创建/更新角色
# --------------------------------------------------------
log '开始创建/更新角色...'

for role in "${!roles_files[@]}"; do
	log "处理角色: '$role'"

	declare body_file
	body_file="${BASH_SOURCE[0]%/*}/roles/${roles_files[$role]:-}"
	
	if [[ ! -f "${body_file:-}" ]]; then
		sublog "未找到角色配置文件: '${body_file}'，跳过"
		continue
	fi

	sublog '创建/更新角色'
	ensure_role "$role" "$(<"${body_file}")"
done

# --------------------------------------------------------
# 创建/更新用户
# --------------------------------------------------------
log '开始创建/更新用户...'

for user in "${!users_passwords[@]}"; do
	log "处理用户: '$user'"
	
	if [[ -z "${users_passwords[$user]:-}" ]]; then
		sublog '未设置密码，跳过'
		continue
	fi

	declare -i user_exists=0
	user_exists="$(check_user_exists "$user")"

	if ((user_exists)); then
		sublog '用户已存在，更新密码'
		set_user_password "$user" "${users_passwords[$user]}"
	else
		if [[ -z "${users_roles[$user]:-}" ]]; then
			suberr '未定义角色，跳过创建'
			continue
		fi

		sublog '用户不存在，创建新用户'
		create_user "$user" "${users_passwords[$user]}" "${users_roles[$user]}"
	fi
done

log '初始化完成'
