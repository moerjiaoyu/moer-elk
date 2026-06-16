#!/usr/bin/env bash
# ============================================
# Elasticsearch Setup Utility Functions
# 工具函数库，提供与 Elasticsearch API 交互的通用函数
# ============================================

# ------------------------------
# 日志函数
# ------------------------------

# 记录普通日志信息
function log {
	echo "[+] $1"
}

# 记录子级日志信息（缩进显示）
function sublog {
	echo "   ⠿ $1"
}

# 记录错误信息（输出到 stderr）
function err {
	echo "[x] $1" >&2
}

# 记录子级错误信息（输出到 stderr）
function suberr {
	echo "   ⍉ $1" >&2
}

# ------------------------------
# HTTP 请求辅助函数
# ------------------------------

# 为 curl 命令添加通用参数（如认证信息）
# 参数: args_var_name - 参数数组变量名
function augment_curl_args {
	local args_var_name=$1
	local -n args_ref="${args_var_name}"
	
	# 如果设置了 ELASTIC_PASSWORD，则添加认证参数
	if [[ -n "${ELASTIC_PASSWORD:-}" ]]; then
		args_ref+=( '-u' "elastic:${ELASTIC_PASSWORD}" )
	fi
}

# ------------------------------
# Elasticsearch 状态检查函数
# ------------------------------

# 等待 Elasticsearch 服务启动（轮询直到返回 HTTP 200）
function wait_for_elasticsearch {
	local elasticsearch_host="${ELASTICSEARCH_HOST:-elasticsearch}"

	# 构建 curl 参数
	local -a args=( '-s' '-D-' '-m15' '-w' '%{http_code}' "http://${elasticsearch_host}:9200/" )

	# 添加认证参数
	augment_curl_args args

	local -i result=1
	local output

	# 最多重试 60 次，每次间隔 5 秒（总计 300 秒）
	for _ in $(seq 1 60); do
		local -i exit_code=0
		output="$(curl "${args[@]}")" || exit_code=$?

		if ((exit_code)); then
			result=$exit_code
		fi

		# 检查 HTTP 响应码是否为 200
		if [[ "${output: -3}" -eq 200 ]]; then
			result=0
			break
		fi

		sleep 5
	done

	# 如果失败且响应码不是 000（连接失败），打印响应内容
	if ((result)) && [[ "${output: -3}" -ne 000 ]]; then
		echo -e "\n${output::-3}"
	fi

	return $result
}

# 等待 Elasticsearch 内置用户初始化完成
function wait_for_builtin_users {
	local elasticsearch_host="${ELASTICSEARCH_HOST:-elasticsearch}"

	# 构建 curl 参数
	local -a args=( '-s' '-D-' '-m15' "http://${elasticsearch_host}:9200/_security/user?pretty" )

	# 添加认证参数
	augment_curl_args args

	local -i result=1
	local line
	local -i exit_code
	local -i num_users

	# 最多重试 30 次，每次间隔 1 秒（总计 30 秒）
	for _ in $(seq 1 30); do
		num_users=0

		# 读取 curl 输出并统计内置用户数量
		# 参考: https://unix.stackexchange.com/a/176703/152409
		while IFS= read -r line || ! exit_code="$line"; do
			if [[ "$line" =~ _reserved.+true ]]; then
				(( num_users++ ))
			fi
		done < <(curl "${args[@]}"; printf '%s' "$?")

		if ((exit_code)); then
			result=$exit_code
		fi

		# 期望结果中包含多个内置用户（不仅仅是 elastic）
		if (( num_users > 1 )); then
			result=0
			break
		fi

		sleep 1
	done

	return $result
}

# ------------------------------
# 用户管理函数
# ------------------------------

# 检查指定用户是否存在
# 参数: username - 用户名
# 返回: 0=存在, 1=不存在, 非零=出错
function check_user_exists {
	local username=$1
	local elasticsearch_host="${ELASTICSEARCH_HOST:-elasticsearch}"

	# 构建 curl 参数
	local -a args=( '-s' '-D-' '-m15' '-w' '%{http_code}'
		"http://${elasticsearch_host}:9200/_security/user/${username}"
		)

	# 添加认证参数
	augment_curl_args args

	local -i result=1
	local -i exists=0
	local output

	output="$(curl "${args[@]}")"
	
	# 检查响应码
	if [[ "${output: -3}" -eq 200 || "${output: -3}" -eq 404 ]]; then
		result=0
	fi
	if [[ "${output: -3}" -eq 200 ]]; then
		exists=1
	fi

	# 输出结果
	if ((result)); then
		echo -e "\n${output::-3}"
	else
		echo "$exists"
	fi

	return $result
}

# 设置指定用户的密码
# 参数: username - 用户名, password - 新密码
function set_user_password {
	local username=$1
	local password=$2
	local elasticsearch_host="${ELASTICSEARCH_HOST:-elasticsearch}"

	# 构建 curl 参数
	local -a args=( '-s' '-D-' '-m15' '-w' '%{http_code}'
		"http://${elasticsearch_host}:9200/_security/user/${username}/_password"
		'-X' 'POST'
		'-H' 'Content-Type: application/json'
		'-d' "{\"password\" : \"${password}\"}"
		)

	# 添加认证参数
	augment_curl_args args

	local -i result=1
	local output

	output="$(curl "${args[@]}")"
	if [[ "${output: -3}" -eq 200 ]]; then
		result=0
	fi

	if ((result)); then
		echo -e "\n${output::-3}\n"
	fi

	return $result
}

# 创建新用户
# 参数: username - 用户名, password - 密码, role - 角色名
function create_user {
	local username=$1
	local password=$2
	local role=$3
	local elasticsearch_host="${ELASTICSEARCH_HOST:-elasticsearch}"

	# 构建 curl 参数
	local -a args=( '-s' '-D-' '-m15' '-w' '%{http_code}'
		"http://${elasticsearch_host}:9200/_security/user/${username}"
		'-X' 'POST'
		'-H' 'Content-Type: application/json'
		'-d' "{\"password\":\"${password}\",\"roles\":[\"${role}\"]}"
		)

	# 添加认证参数
	augment_curl_args args

	local -i result=1
	local output

	output="$(curl "${args[@]}")"
	if [[ "${output: -3}" -eq 200 ]]; then
		result=0
	fi

	if ((result)); then
		echo -e "\n${output::-3}\n"
	fi

	return $result
}

# ------------------------------
# 角色管理函数
# ------------------------------

# 创建或更新角色
# 参数: name - 角色名, body - 角色配置 JSON
function ensure_role {
	local name=$1
	local body=$2
	local elasticsearch_host="${ELASTICSEARCH_HOST:-elasticsearch}"

	# 构建 curl 参数
	local -a args=( '-s' '-D-' '-m15' '-w' '%{http_code}'
		"http://${elasticsearch_host}:9200/_security/role/${name}"
		'-X' 'POST'
		'-H' 'Content-Type: application/json'
		'-d' "$body"
		)

	# 添加认证参数
	augment_curl_args args

	local -i result=1
	local output

	output="$(curl "${args[@]}")"
	if [[ "${output: -3}" -eq 200 ]]; then
		result=0
	fi

	if ((result)); then
		echo -e "\n${output::-3}\n"
	fi

	return $result
}
