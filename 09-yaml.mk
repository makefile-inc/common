define INCLUDE_DOCKER_UTILS
${INCLUDE_BASH} \
${INCLUDE_SPLIT} \
function __yaml_no_transform() { \
	echo -n "$${1:-}"; \
}; \
function __yq_run_content() { \
	local content="$$1"; \
	shift; \
	local yq_b="$(YQ_BIN_FULL)"; \
	echo "$$1" | "$$yq_b" "$$@"; \
	return $$?
}; \
function __yq_run_file() { \
	local yaml_file="$$1"; \
	shift; \
	local yq_b="$(YQ_BIN_FULL)"; \
	"$$yq_b" "$$@" "$$yaml_file"; \
	return $$?
}; \
function yaml_check_valid() { \
	local yq_b="$(YQ_BIN_FULL)"; \
	if ! __yq_run_content "$$1" '.' > /dev/null; then \
		echo_error "yaml $${2:-} is invalid"; \
		return 1; \
	fi; \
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
		local v_pat=".$$k"; \
		local v=""; \
		if ! v="$$($$run_fun" "$$yaml_str_or_file" -r "$$v_pat")"; then \
			echo_error "cannot extract value for key '$$k'"; \
			return 1; \
		fi; \
		if ! v="$$(transform_vals_fun "$$v" "$$k")"; then \
			echo_error "cannot transform value for key '$$k'"; \
			return 1; \
		fi
		__dest_yaml_kv["$$k"]="$$v"; \
	done; \
	return 0; \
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
};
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
	if ! __yaml_extract_key_val "__yq_run_file" "$$file_path" "$$dest_dict_name" "$$transform_vals_fun"; then \
		echo_error "cannot extract dict from yaml file '$$file_path'"; \
		return 1; \
	fi; \
	return 0; \
};
endef