# Copyright 2026
# license that can be found in the LICENSE file.

# INCLUDE_YAML_UTILS - add next sh functions:
#   yaml_check_valid - validate yaml string content
#     Function returns 0 if yaml is valid, 1 otherwise.
#     Arguments:
#       $1 - yaml content string
#            Required.
#       $2 - yaml description/name for error logging
#            Optional.
#   yaml_check_valid_file - validate yaml file
#     Function returns 0 if file exists and contains valid yaml, 1 otherwise.
#     Arguments:
#       $1 - path to yaml file
#            Required.
#       $2 - allow empty file flag ("true" to allow empty file)
#            Optional. By default empty file treated as invalid.
#   yaml_extract_key_val - extract top-level key-value pairs from yaml string into bash associative array
#     WARNING! Do not call inside sub-shell like $() because destination dict
#     is passed by name (nameref) and will not be modified in parent shell!
#     Function returns 0 on success, 1 on invalid yaml or extraction/transform error.
#     Arguments:
#       $1 - yaml content string
#            Required.
#       $2 - destination associative array (declare -A) variable name
#            Required.
#       $3 - value transform function name
#            Called for each extracted pair as: <func> "<value>" "<key>"
#            Should output transformed value to stdout and return 0.
#            Optional. By default value is used as-is.
#   yaml_extract_key_val_from_file - extract top-level key-value pairs from yaml file into bash associative array
#     WARNING! Do not call inside sub-shell like $() because destination dict
#     is passed by name (nameref) and will not be modified in parent shell!
#     Function returns 0 on success, 1 on invalid/missing file or extraction/transform error.
#     Arguments:
#       $1 - path to yaml file
#            Required.
#       $2 - destination associative array (declare -A) variable name
#            Required.
#       $3 - value transform function name
#            Called for each extracted pair as: <func> "<value>" "<key>"
#            Should output transformed value to stdout and return 0.
#            Optional. By default value is used as-is.
#     Also, can be passed next envs:
#       CAN_EMPTY_YAML_FILE=true - allow empty yaml file without error (dest dict remains untouched)
# Example include:
#   @${INCLUDE_YAML_UTILS} \ - slash is required!
# Can be included multiple times because sh redeclare function without error
define INCLUDE_YAML_UTILS
# ==============================================================================
# INCLUDE_YAML_UTILS
# Набор Bash-функций для валидации, чтения и модификации YAML и JSON данных
# (благодаря обратной совместимости YAML 1.2 с JSON).
#
# Зависимости:
#   - YQ_BIN_FULL: путь к исполняемому файлу yq (mikefarah/yq v4+)
#   - INCLUDE_BASH (echo_error, is_dict_var, is_array_var, is_function_declared)
#
# Переменные окружения (опциональные):
#   - CAN_EMPTY_YAML_FILE=true : разрешить пустые файлы в yaml_extract_key_val_from_file
#   - AS_JSON=true             : выводить результат в формате JSON вместо YAML
#                                в функциях yaml_set_* и yaml_delete_*
#
# Публичные функции:
#   - yaml_check_valid <content> [label]
#   - yaml_check_valid_file <file_path> [can_empty]
#   - yaml_extract_key_val <content> <dest_dict_name> [transform_func]
#   - yaml_extract_key_val_from_file <file_path> <dest_dict_name> [transform_func]
#   - yaml_extract_val <content> <key_path>
#   - yaml_extract_val_from_file <file_path> <key_path>
#   - yaml_extract_array <content> <key_path> <dest_arr_name> [transform_func]
#   - yaml_extract_array_from_file <file_path> <key_path> <dest_arr_name> [transform_func]
#   - yaml_set_key <content> <key_path> <val> -> stdout
#   - yaml_set_key_in_file <file_path> <key_path> <val>
#   - yaml_delete_key <content> <key_path> -> stdout
#   - yaml_delete_key_in_file <file_path> <key_path>
# ==============================================================================
define INCLUDE_YAML_UTILS
${INCLUDE_BASH} \
${INCLUDE_SPLIT} \
function __yaml_no_transform() { \
	echo -n "$${1:-}"; \
}; \
function __yq_run_content() { \
	local content="$$1"; \
	shift; \
	local yq_b="$(YQ_BIN_FULL)"; \
	if [ ! -x "$$yq_b" ]; then \
		echo_error "yq not installed. should add 'install/yq' target"; \
		return 1; \
	fi; \
	printf '%s\n' "$$content" | "$$yq_b" "$$@"; \
	return $$?; \
}; \
function __yq_run_file() { \
	local yaml_file="$$1"; \
	shift; \
	local yq_b="$(YQ_BIN_FULL)"; \
	if [ ! -x "$$yq_b" ]; then \
		echo_error "yq not installed. should add 'install/yq' target"; \
		return 1; \
	fi; \
	"$$yq_b" "$$@" "$$yaml_file"; \
	return $$?; \
}; \
function yaml_check_valid() { \
	if ! __yq_run_content "$$1" '.' > /dev/null; then \
		echo_error "yaml $${2:-} is invalid"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_check_valid_file() { \
	local file_to_check="$$1"; \
	local can_empty_file="$${2:-}"; \
	if [[ "$$can_empty_file" == "true" ]]; then \
		if [ ! -f "$$file_to_check" ]; then \
			echo_error "yaml file '$$file_to_check' not found"; \
			return 1; \
		fi; \
		if [ ! -s "$$file_to_check" ]; then \
			return 0; \
		fi; \
	else \
		if [ ! -s "$$file_to_check" ]; then \
			echo_error "yaml file '$$file_to_check' not found or empty"; \
			return 1; \
		fi; \
	fi; \
	if ! __yq_run_file "$$file_to_check" '.' > /dev/null; then \
		echo_error "yaml file '$$file_to_check' is invalid"; \
		return 1; \
	fi; \
	return 0; \
}; \
function __yaml_extract_key_val() { \
	local run_fun="$$1"; \
	local yaml_str_or_file="$$2"; \
	local dest_dict_name="$$3"; \
	local transform_vals_fun="$${4:-}"; \
	if ! is_dict_var "$$dest_dict_name"; then \
		echo_error "yaml kv dest dict name '$$dest_dict_name' not dict"; \
		return 1; \
	fi; \
	if [ -z "$$transform_vals_fun" ]; then \
		transform_vals_fun="__yaml_no_transform"; \
	fi; \
	if ! is_function_declared "$$transform_vals_fun"; then \
		echo_error "yaml kv transform vals func '$$transform_vals_fun' not declared"; \
		return 1; \
	fi; \
	local -n __dest_yaml_kv="$$dest_dict_name"; \
	for k in $$("$$run_fun" "$$yaml_str_or_file" '. | keys[]'); do \
		local v_pat=".[\"$$k\"]"; \
		local v=""; \
		if ! v="$$("$$run_fun" "$$yaml_str_or_file" -r "$$v_pat")"; then \
			echo_error "cannot extract value for key '$$k'"; \
			return 1; \
		fi; \
		if ! v="$$("$$transform_vals_fun" "$$v" "$$k")"; then \
			echo_error "cannot transform value for key '$$k'"; \
			return 1; \
		fi; \
		__dest_yaml_kv["$$k"]="$$v"; \
	done; \
	return 0; \
}; \
function __yaml_extract_array() { \
	local run_fun="$$1"; \
	local yaml_str_or_file="$$2"; \
	local key_path="$$3"; \
	local dest_arr_name="$$4"; \
	local transform_vals_fun="$${5:-}"; \
	if ! is_array_var "$$dest_arr_name"; then \
		echo_error "yaml array dest name '$$dest_arr_name' not array"; \
		return 1; \
	fi; \
	if [ -z "$$transform_vals_fun" ]; then \
		transform_vals_fun="__yaml_no_transform"; \
	fi; \
	if ! is_function_declared "$$transform_vals_fun"; then \
		echo_error "yaml kv transform vals func '$$transform_vals_fun' not declared"; \
		return 1; \
	fi; \
	local -n __dest_yaml_arr="$$dest_arr_name"; \
	local indx="-1"; \
	for v in $$("$$run_fun" "$$yaml_str_or_file" -r ".$$key_path[]"); do \
		((indx++)) || true; \
		if ! v="$$("$$transform_vals_fun" "$$v")"; then \
			echo_error "cannot transform value for index $$indx"; \
			return 1; \
		fi; \
		__dest_yaml_arr["$$indx"]="$$v"; \
	done; \
	return 0; \
}; \
function __yaml_build_set_expr() { \
	local key_path="$$1"; \
	local val="$$2"; \
	local val_type="$${3:-$${YAML_SET_TYPE:-str}}"; \
	case "$$val_type" in \
		str) \
			local escaped_val="$${val//\\/\\\\}"; \
			escaped_val="$${escaped_val//\"/\\\"}"; \
			echo -n ".$$key_path = \"$$escaped_val\""; \
			return 0; \
			;; \
		num) \
			if ! [[ "$$val" =~ ^-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$$ ]]; then \
				echo_error "value '$$val' for key '$$key_path' is not valid number"; \
				return 1; \
			fi; \
			echo -n ".$$key_path = $$val"; \
			return 0; \
			;; \
		bool) \
			if [[ "$$val" != "true" && "$$val" != "false" ]]; then \
				echo_error "value '$$val' for key '$$key_path' is not valid bool (expected true or false)"; \
				return 1; \
			fi; \
			echo -n ".$$key_path = $$val"; \
			return 0; \
			;; \
		null) \
			echo -n ".$$key_path = null"; \
			return 0; \
			;; \
		raw) \
			if [ -z "$$val" ]; then \
				echo_error "raw value for key '$$key_path' cannot be empty"; \
				return 1; \
			fi; \
			echo -n ".$$key_path = $$val"; \
			return 0; \
			;; \
		*) \
			echo_error "unknown val type '$$val_type' for key '$$key_path' (supported: str, num, bool, null, raw)"; \
			return 1; \
			;; \
	esac; \
}; \
function yaml_extract_key_val() { \
	local content="$$1"; \
	local dest_dict_name="$$2"; \
	local transform_vals_fun="$${3:-}"; \
	if ! yaml_check_valid "$$content"; then \
		echo_error "cannot extract dict from yaml"; \
		return 1; \
	fi; \
	__yaml_extract_key_val "__yq_run_content" "$$content" "$$dest_dict_name" "$$transform_vals_fun"; \
	return $$?; \
}; \
function yaml_extract_key_val_from_file() { \
	local file_path="$$1"; \
	local dest_dict_name="$$2"; \
	local transform_vals_fun="$${3:-}"; \
	if ! yaml_check_valid_file "$$file_path" "$${CAN_EMPTY_YAML_FILE:-}"; then \
		echo_error "cannot extract dict from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	if [ ! -s "$$file_path" ]; then \
		return 0; \
	fi; \
	if ! __yaml_extract_key_val "__yq_run_file" "$$file_path" "$$dest_dict_name" "$$transform_vals_fun"; then \
		echo_error "cannot extract dict from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_extract_val_from_file() { \
	local file_path="$$1"; \
	local key_path="$$2"; \
	if ! yaml_check_valid_file "$$file_path"; then \
		echo_error "cannot extract val for key '$$key_path' from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	local v=""; \
	if ! v="$$(__yq_run_file "$$file_path" -r ".$$key_path")"; then \
		echo_error "cannot extract val for key '$$key_path' from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	echo -n "$$v"; \
	return 0; \
}; \
function yaml_extract_val() { \
	local content="$$1"; \
	local key_path="$$2"; \
	if ! yaml_check_valid "$$content"; then \
		echo_error "cannot extract val for key '$$key_path'"; \
		return 1; \
	fi; \
	local v=""; \
	if ! v="$$(__yq_run_content "$$content" -r ".$$key_path")"; then \
		echo_error "cannot extract val for key '$$key_path'"; \
		return 1; \
	fi; \
	echo -n "$$v"; \
	return 0; \
}; \
function yaml_extract_array_from_file() { \
	local file_path="$$1"; \
	local key_path="$$2"; \
	local dest_arr_name="$$3"; \
	local transform_vals_fun="$${4:-}"; \
	if ! yaml_check_valid_file "$$file_path"; then \
		echo_error "cannot extract array val for key '$$key_path' from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	if ! __yaml_extract_array "__yq_run_file" "$$file_path" "$$key_path" "$$dest_arr_name" "$$transform_vals_fun"; then \
		echo_error "cannot extract array for key '$$key_path' from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_extract_array() { \
	local content="$$1"; \
	local key_path="$$2"; \
	local dest_arr_name="$$3"; \
	local transform_vals_fun="$${4:-}"; \
	if ! yaml_check_valid "$$content"; then \
		echo_error "cannot extract array val for key '$$key_path'"; \
		return 1; \
	fi; \
	if ! __yaml_extract_array "__yq_run_content" "$$content" "$$key_path" "$$dest_arr_name" "$$transform_vals_fun"; then \
		echo_error "cannot extract array for key '$$key_path'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_set_key_in_file() { \
	local file_path="$$1"; \
	local key_path="$$2"; \
	local val="$$3"; \
	local val_type="$${4:-$${YAML_SET_TYPE:-str}}"; \
	if ! yaml_check_valid_file "$$file_path"; then \
		echo_error "cannot set val for key '$$key_path' in yaml file '$$file_path'"; \
		return 1; \
	fi; \
	local expr=""; \
	if ! expr="$$(__yaml_build_set_expr "$$key_path" "$$val" "$$val_type")"; then \
		return 1; \
	fi; \
	local -a yq_args=("-i"); \
	if [ -n "$${AS_JSON:-}" ]; then \
		yq_args+=("-o=json"); \
	else \
		yq_args+=("-o=yaml"); \
	fi; \
	if ! __yq_run_file "$$file_path" "$${yq_args[@]}" "$$expr" > /dev/null; then \
		echo_error "cannot set val for key '$$key_path' in yaml file '$$file_path'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_set_key() { \
	local content="$$1"; \
	local key_path="$$2"; \
	local val="$$3"; \
	local val_type="$${4:-$${YAML_SET_TYPE:-str}}"; \
	if ! yaml_check_valid "$$content"; then \
		echo_error "cannot set val for key '$$key_path'"; \
		return 1; \
	fi; \
	local expr=""; \
	if ! expr="$$(__yaml_build_set_expr "$$key_path" "$$val" "$$val_type")"; then \
		return 1; \
	fi; \
	local -a yq_args=(); \
	if [ -n "$${AS_JSON:-}" ]; then \
		yq_args+=("-o=json"); \
	else \
		yq_args+=("-o=yaml"); \
	fi; \
	if ! __yq_run_content "$$content" "$${yq_args[@]}" "$$expr"; then \
		echo_error "cannot set val for key '$$key_path'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_delete_key_in_file() { \
	local file_path="$$1"; \
	local key_path="$$2"; \
	if ! yaml_check_valid_file "$$file_path"; then \
		echo_error "cannot delete key '$$key_path' in yaml file '$$file_path'"; \
		return 1; \
	fi; \
	local -a yq_args=("-i"); \
	if [ -n "$${AS_JSON:-}" ]; then \
		yq_args+=("-o=json"); \
	else \
		yq_args+=("-o=yaml"); \
	fi; \
	if ! __yq_run_file "$$file_path" "$${yq_args[@]}" "del(.$$key_path)" > /dev/null; then \
		echo_error "cannot delete key '$$key_path' in yaml file '$$file_path'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function yaml_delete_key() { \
	local content="$$1"; \
	local key_path="$$2"; \
	if ! yaml_check_valid "$$content"; then \
		echo_error "cannot delete key '$$key_path'"; \
		return 1; \
	fi; \
	local -a yq_args=(); \
	if [ -n "$${AS_JSON:-}" ]; then \
		yq_args+=("-o=json"); \
	else \
		yq_args+=("-o=yaml"); \
	fi; \
	if ! __yq_run_content "$$content" "$${yq_args[@]}" "del(.$$key_path)"; then \
		echo_error "cannot delete key '$$key_path'"; \
		return 1; \
	fi; \
	return 0; \
};
endef