# Copyright 2026
# license that can be found in the LICENSE file.

__DEFAULT_COMPOSE_FILE = $(CURDIR)/docker-compose.yaml
__DEFAULT_DOCKER_FILE = $(CURDIR)/Dockerfile

##@ Common. Docker and docker compose

# INCLUDE_DOCKER_UTILS - add next sh functions:
#   docker_slugify_tag - prepare string for using as docker tag
#     Arguments:
#       $1 - string for slugify
#   docker_build - build docker image with tag
#     Function output to stdout (or to variable passed via env RES_TAG_DEST_VAR) result tag of build with image sha in format
#       repo/image@sha256:...
#     All docker output will send to stderr.
#     WARNING! If DOCKER_IMAGE_BUILD_AND_PUSH not set, function output local digest.
#     This digest can be different with pushed image in repo.
#     If you need to save tag to file, please use output
#     that got with DOCKER_IMAGE_BUILD_AND_PUSH set!
#     Also, every push can modify digest and you will get different digest on each push!
#     Function returns 255 code with invalid params or internal errors.
#     Otherwise returns exit code from last docker operation.
#     Arguments:
#       $1 - tag
#            Can be passed via env DOCKER_IMAGE_BUILD_TAG
#            Required.
#       $2 - build args dict name.
#            WARNING! If you pass build args dict, pass result tag destination var
#            via RES_TAG_DEST_VAR env and do not use sub-shell like $()
#            because dict will not pass to sub-shell!
#            Optional.
#       $3 - labels dict name.
#            WARNING! If you pass labels dict, pass result tag destination var
#            via RES_TAG_DEST_VAR env and do not use sub-shell like $()
#            because dict will not pass to sub-shell!
#            Optional.
#       $4 - docker file to build
#            Can be passed via env DOCKER_IMAGE_BUILD_FILE
#            Optional. By default $(CURDIR)/Dockerfile
#       $5 - docker context
#            Can be passed via env DOCKER_IMAGE_BUILD_CONTEXT
#            Optional. By default '.'
#     Also, can be passed next envs:
#       DOCKER_IMAGE_BUILD_AND_PUSH=true - for push after build
#       RES_TAG_DEST_VAR=var_name - set result tag to variable instead of print to stdout
#       DOCKER_IMAGE_BUILD_PLAIN_OUT=true - for enable plain output for build
#       DOCKER_IMAGE_BUILD_CACHE_SOURCE="cache_source" - add cache source
#       DOCKER_IMAGE_BUILD_PLATFORMS="linux/amd64,linux/arm64" - build multi-arch image via docker buildx (requires DOCKER_IMAGE_BUILD_AND_PUSH=true)
#       DOCKER_IMAGE_BUILD_BUILDER="builder_name" - buildx builder instance name
#       DOCKER_IMAGE_BUILD_AUTO_BUILDER=true - automatically create/use docker-container buildx builder if current driver does not support multi-arch
#       DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true - skip local QEMU binfmt handler check (e.g. for remote buildx nodes)
#   docker_build_tag_consume - build docker image with tag consume function
#     Function output to stdout (or to variable passed via env RES_TAG_DEST_VAR) result tag of build with image sha in format
#       repo/image@sha256:...
#     All docker output will send to stderr.
#     WARNING! If DOCKER_IMAGE_BUILD_AND_PUSH not set, function output local digest.
#     This digest can be different with pushed image in repo.
#     If you need to save tag to file, please use output
#     that got with DOCKER_IMAGE_BUILD_AND_PUSH set!
#     Also, every push can modify digest and you will get different digest on each push!
#     Function returns 255 code with invalid params or internal errors.
#     Otherwise returns exit code from last docker operation.
#     Arguments:
#       $1 - tag consume function name. docker file pass to function as first arg
#            Can be passed via env DOCKER_IMAGE_BUILD_TAG_FUNC
#            Required.
#       $2 - build args dict name.
#            WARNING! If you pass build args dict, pass result tag destination var
#            via RES_TAG_DEST_VAR env and do not use sub-shell like $()
#            because dict will not pass to sub-shell!
#            Optional.
#       $3 - labels dict name.
#            WARNING! If you pass labels dict, pass result tag destination var
#            via RES_TAG_DEST_VAR env and do not use sub-shell like $()
#            because dict will not pass to sub-shell!
#            Optional.
#       $4 - docker file to build
#            Can be passed via env DOCKER_IMAGE_BUILD_FILE
#            Optional. By default $(CURDIR)/Dockerfile
#       $5 - docker context
#            Can be passed via env DOCKER_IMAGE_BUILD_CONTEXT
#            Optional. By default '.'
#     Also, can be passed next envs:
#       DOCKER_IMAGE_BUILD_AND_PUSH=true - for push after build
#       RES_TAG_DEST_VAR=var_name - set result tag to variable instead of print to stdout
#       DOCKER_IMAGE_BUILD_PLAIN_OUT=true - for enable plain output for build
#       DOCKER_IMAGE_BUILD_CACHE_SOURCE="cache_source" - add cache source
#       DOCKER_IMAGE_BUILD_PLATFORMS="linux/amd64,linux/arm64" - build multi-arch image via docker buildx (requires DOCKER_IMAGE_BUILD_AND_PUSH=true)
#       DOCKER_IMAGE_BUILD_BUILDER="builder_name" - buildx builder instance name
#       DOCKER_IMAGE_BUILD_AUTO_BUILDER=true - automatically create/use docker-container buildx builder if current driver does not support multi-arch
#       DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true - skip local QEMU binfmt handler check (e.g. for remote buildx nodes)
#   docker_build_and_push - build and push docker image
#     Function output to stdout (or to variable passed via env RES_TAG_DEST_VAR) result tag of build with image sha in format
#       repo/image@sha256:...
#     All docker output will send to stderr.
#     WARNING! If DOCKER_IMAGE_BUILD_AND_PUSH not set, function output local digest.
#     This digest can be different with pushed image in repo.
#     If you need to save tag to file, please use output
#     that got with DOCKER_IMAGE_BUILD_AND_PUSH set!
#     Also, every push can modify digest and you will get different digest on each push!
#     Function returns 255 code with invalid params or internal errors.
#     Otherwise returns exit code from last docker operation.
#     Arguments:
#       $1  - docker build function
#             Should be docker_build_tag_consume or docker_build
#             Required.
#       $... - another args passed to docker build function
#   get_image_labels - consume docker image labels to dict
#     WARNING! Do not call inside a subshell $() because changes to the destination
#     nameref dict will be lost in the parent shell.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - docker image name.
#            Required.
#       $2 - dest dict variable name.
#            Required.
#   get_containers_with_labels_obj - returns json array with docker containers but Labels is object
#     Arguments: do not take any arguments
#   get_containers_by_label - returns json array (returned from get_containers_with_labels_obj) with docker containers filtered by label
#     Arguments:
#       $1 - label key
#       $2 - label val
# Example:
# _test/docker: export DOCKER_IMAGE_BUILD_TAG = nmit212/makefile-common:test
# _test/docker: export DOCKER_IMAGE_BUILD_FILE = $(CURDIR)/docker/Dockerfile
# _test/docker: export DOCKER_IMAGE_BUILD_CONTEXT = $(CURDIR)/docker
# _test/docker:
# 	@${INCLUDE_DOCKER_UTILS} \
# 	declare -A my_dict=(); \
# 	my_dict["FIRST_ARG"]="first"; \
# 	my_dict["SECOND_ARG"]="second"; \
# 	function tag_c() { \
# 		echo_info "Passed docker file: '$$1'"; \
# 		echo -n "nmit212/makefile-common:consume-1"; \
# 	}; \
# 	id_dest=""; \
# 	if ! RES_TAG_DEST_VAR="id_dest" docker_build_tag_consume "tag_c" "my_dict" > /dev/null; then \
# 		exit_with_err "Build failed"; \
# 	fi; \
# 	echo_info "Result id: '$$id_dest'"
# Example include:
#   @${INCLUDE_DOCKER_UTILS} \ - slash is required!
# Can be included multiple times because sh redeclare function without error
define INCLUDE_DOCKER_UTILS
${INCLUDE_BASH} \
${INCLUDE_STRINGS} \
function docker_slugify_tag() { \
	local input="$$1"; \
	local slug="$${input,,}"; \
	slug="$${slug//[^a-z0-9.-]/-}"; \
	while [[ "$$slug" == *--* ]]; do \
		slug="$${slug//--/-}"; \
	done; \
	while [[ "$$slug" == .* || "$$slug" == -* ]]; do \
		slug="$${slug:1}"; \
	done; \
	slug="$${slug%-}"; \
	echo -n "$${slug:0:128}"; \
}; \
function __strip_tag_from_image() { \
	local tag="$$1"; \
	local image_name="$$tag"; \
	local last_part="$${tag##*/}"; \
	if [[ "$$last_part" == *":"* ]]; then \
		image_name="$${tag%:*}"; \
	fi; \
	echo -n "$$image_name"; \
	return 0; \
}; \
function __out_full_id_tag() { \
	local id="$$(trim_spaces "$$1")"; \
	local tag="$$2"; \
	if [ -z "$$id" ]; then \
		echo -n ""; \
		return 0; \
	fi; \
	local image_name="$$(__strip_tag_from_image "$$tag")"; \
	if [[ "$$id" != "sha256:"* ]]; then \
		id="sha256:$${id}"; \
	fi; \
	echo -n "$${image_name}@$${id}"; \
	return 0; \
}; \
function __remove_id_file() { \
	local id_file="$$1"; \
	if [ -n "$$id_file" ] && [ -f "$$id_file" ]; then \
		rm -f "$$id_file" >&2 || true; \
	fi; \
}; \
function __get_id_and_remove_id_file() { \
	local id_file="$$1"; \
	local tag="$$2"; \
	if [ -z "$$id_file" ]; then \
		echo -n ""; \
		return 0; \
	fi; \
	local id=""; \
	if ! id="$$(cat "$$id_file")"; then \
		echo_error "cannot read docker image id file '$$id_file'"; \
		id=""; \
	fi; \
	__remove_id_file "$$id_file"; \
	echo -n "$$(__out_full_id_tag "$$id" "$$tag")"; \
	return 0; \
}; \
function __get_repo_digest_for_tag() { \
	local tag="$$1"; \
	local image_repo="$$(__strip_tag_from_image "$$tag")"; \
	image_repo="$${image_repo#docker.io/}"; \
	image_repo="$${image_repo#index.docker.io/}"; \
	image_repo="$${image_repo#library/}"; \
	local all_digests=""; \
	if ! all_digests="$$(docker image inspect --format='{{range .RepoDigests}}{{println .}}{{end}}' "$$tag" 2>/dev/null)"; then \
		echo -n ""; \
		return 1; \
	fi; \
	local line=""; \
	while IFS= read -r line; do \
		line="$$(trim_spaces "$$line")"; \
		if [[ "$$line" == "$${image_repo}@"* ]]; then \
			echo -n "$$line"; \
			return 0; \
		fi; \
	done <<< "$$all_digests"; \
	echo -n ""; \
	return 1; \
}; \
function __docker_push() { \
	local tag="$$1"; \
	local id_file="$$2"; \
	local ret_code="0"; \
	if docker image push "$$tag" >&2; then \
		echo "" >&2; \
		local repo_digest=""; \
		repo_digest="$$(__get_repo_digest_for_tag "$$tag" || true)"; \
		if [ -n "$$repo_digest" ]; then \
			__remove_id_file "$$id_file"; \
			echo -n "$$repo_digest"; \
			return 0; \
		fi; \
		echo_warn "cannot extract RepoDigest after push for '$$tag'. Fallback to local image id"; \
		__get_id_and_remove_id_file "$$id_file" "$$tag"; \
		return 0; \
	else \
		ret_code="$$?"; \
	fi; \
	__remove_id_file "$$id_file"; \
	echo "" >&2; \
	echo_error "cannot push image '$$tag'"; \
	return "$$ret_code"; \
}; \
function __docker_push_if_set_env() { \
	local tag="$$1"; \
	local id_file="$$2"; \
	if [ -z "$${DOCKER_IMAGE_BUILD_AND_PUSH:-}" ]; then \
		echo_warn "DOCKER_IMAGE_BUILD_AND_PUSH is not set. Output local image id (cannot be used for remote pull)"; \
		__get_id_and_remove_id_file "$$id_file" "$$tag"; \
		return $$?; \
	fi; \
	echo_info "DOCKER_IMAGE_BUILD_AND_PUSH set. Push image '$$tag'"; \
	__docker_push "$$tag" "$$id_file"; \
	return $$?; \
}; \
function __check_buildx_platforms() { \
	if [ -n "$${DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK:-}" ]; then \
		return 0; \
	fi; \
	local platforms="$$1"; \
	local host_arch="$$(uname -m)"; \
	local native_plat=""; \
	case "$$host_arch" in \
		x86_64|amd64) native_plat="linux/amd64" ;; \
		aarch64|arm64) native_plat="linux/arm64" ;; \
		armv7l|armv7) native_plat="linux/arm/v7" ;; \
	esac; \
	local -a plat_list=(); \
	IFS=',' read -r -a plat_list <<< "$$platforms"; \
	local plat=""; \
	for plat in "$${plat_list[@]}"; do \
		plat="$$(trim_spaces "$$plat")"; \
		if [ -z "$$plat" ] || [ "$$plat" == "$$native_plat" ]; then \
			continue; \
		fi; \
		local qemu_bin=""; \
		case "$$plat" in \
			linux/arm64*) qemu_bin="qemu-aarch64" ;; \
			linux/amd64*) qemu_bin="qemu-x86_64" ;; \
			linux/arm*) qemu_bin="qemu-arm" ;; \
			linux/riscv64*) qemu_bin="qemu-riscv64" ;; \
			linux/ppc64le*) qemu_bin="qemu-ppc64le" ;; \
			linux/s390x*) qemu_bin="qemu-s390x" ;; \
		esac; \
		if [ -n "$$qemu_bin" ] && [ ! -e "/proc/sys/fs/binfmt_misc/$$qemu_bin" ] && [ ! -e "/proc/sys/fs/binfmt_misc/buildkit-$$qemu_bin" ]; then \
			echo_error "QEMU binfmt handler '$$qemu_bin' for platform '$$plat' is not registered on host ($$host_arch)"; \
			echo_error "Run 'make docker/buildx/install-qemu' or 'docker run --privileged --rm tonistiigi/binfmt --install all'"; \
			return 255; \
		fi; \
	done; \
	return 0; \
}; \
function __ensure_buildx_builder() { \
	local builder="$${1:-}"; \
	if [ -n "$$builder" ]; then \
		echo -n "$$builder"; \
		return 0; \
	fi; \
	local inspect_out=""; \
	inspect_out="$$(docker buildx inspect 2>/dev/null || true)"; \
	if printf '%s\n' "$$inspect_out" | grep -Eq '^Driver:[[:space:]]*docker-container'; then \
		echo -n ""; \
		return 0; \
	fi; \
	if [ -z "$${DOCKER_IMAGE_BUILD_AUTO_BUILDER:-}" ]; then \
		echo -n ""; \
		return 0; \
	fi; \
	local auto_builder="makefile-common-multiarch"; \
	if ! docker buildx inspect "$$auto_builder" >/dev/null 2>&1; then \
		echo_info "Creating multi-arch buildx builder '$$auto_builder' with docker-container driver"; \
		if ! docker buildx create --name "$$auto_builder" --driver docker-container >/dev/null 2>&1; then \
			echo_error "cannot create buildx builder '$$auto_builder'"; \
			return 255; \
		fi; \
	fi; \
	echo -n "$$auto_builder"; \
	return 0; \
}; \
function __docker_build() { \
	local docker_file="$$1"; \
	local docker_context="$$2"; \
	local tag="$$3"; \
	local build_args_dict="$$4"; \
	local labels_dict="$$5"; \
	if [ ! -f "$$docker_file" ]; then \
		echo_error "first arg docker file '$$docker_file' is not file or not found"; \
		return 255; \
	fi; \
	if [ -z "$$docker_context" ]; then \
		if [ -n "$${DOCKER_IMAGE_BUILD_CONTEXT:-}" ]; then \
			docker_context="$${DOCKER_IMAGE_BUILD_CONTEXT:-}"; \
		else \
			docker_context="."; \
		fi; \
	fi; \
	local context_real=""; \
	if ! context_real="$$(realpath "$$docker_context")"; then \
		echo_error "cannot get real path of docker context '$$docker_context'"; \
		return 255; \
	fi; \
	if [ ! -d "$$context_real" ]; then \
		echo_error "docker context '$$docker_context' ($$context_real) is not dir"; \
		return 255; \
	fi; \
	if [ -z "$$tag" ]; then \
		echo_error "docker tag is empty"; \
		return 255; \
	fi; \
	local platforms="$${DOCKER_IMAGE_BUILD_PLATFORMS:-}"; \
	local builder="$${DOCKER_IMAGE_BUILD_BUILDER:-}"; \
	if [ -n "$$platforms" ] && [ -z "$${DOCKER_IMAGE_BUILD_AND_PUSH:-}" ]; then \
		echo_error "DOCKER_IMAGE_BUILD_PLATFORMS requires DOCKER_IMAGE_BUILD_AND_PUSH=true because multi-arch images cannot be loaded into local docker daemon"; \
		return 255; \
	fi; \
	local -a docker_cmd=("docker"); \
	if [ -n "$$platforms" ]; then \
		if ! __check_buildx_platforms "$$platforms"; then \
			return 255; \
		fi; \
		if ! builder="$$(__ensure_buildx_builder "$$builder")"; then \
			return 255; \
		fi; \
		docker_cmd+=("buildx" "build" "--platform" "$$platforms"); \
		if [ -n "$$builder" ]; then \
			docker_cmd+=("--builder" "$$builder"); \
		fi; \
	else \
		docker_cmd+=("build"); \
	fi; \
	local -a docker_args=( \
		"-f" \
		"$$docker_file" \
		"--tag" \
		"$${tag}" \
	); \
	if [ -n "$${DOCKER_IMAGE_BUILD_PLAIN_OUT:-}" ]; then \
		docker_args+=("--progress=plain"); \
	fi; \
	if [ -n "$${DOCKER_IMAGE_BUILD_CACHE_SOURCE:-}" ]; then \
		docker_args+=("--cache-from"); \
		docker_args+=("$$DOCKER_IMAGE_BUILD_CACHE_SOURCE"); \
	fi; \
	if [ -n "$$build_args_dict" ]; then \
		if ! is_dict_var "$$build_args_dict"; then \
			echo_error "build args dict name '$$build_args_dict' passed but not dict"; \
			return 255; \
		fi; \
		local -n __build_args_dict="$$build_args_dict"; \
		for _name in "$${!__build_args_dict[@]}"; do \
			if [ -z "$$_name" ]; then \
				echo_error "found empty build arg name"; \
				return 255; \
			fi; \
			local _val="$${__build_args_dict[$$_name]}"; \
			docker_args+=("--build-arg"); \
			docker_args+=("$${_name}=$${_val}"); \
		done; \
	fi; \
	if [ -n "$$labels_dict" ]; then \
		if ! is_dict_var "$$labels_dict"; then \
			echo_error "labels dict name '$$labels_dict' passed but not dict"; \
			return 255; \
		fi; \
		local -n __labels_dict="$$labels_dict"; \
		for _name in "$${!__labels_dict[@]}"; do \
			if [ -z "$$_name" ]; then \
				echo_error "found empty label name"; \
				return 255; \
			fi; \
			local _val="$${__labels_dict[$$_name]}"; \
			docker_args+=("--label"); \
			docker_args+=("$${_name}=$${_val}"); \
		done; \
	fi; \
	if [ -n "$$platforms" ]; then \
		local meta_file=""; \
		if ! meta_file="$$(mktemp -t docker-buildx-meta.XXXXXXXXXX)"; then \
			echo_error "cannot create temp file for buildx metadata"; \
			return 255; \
		fi; \
		docker_args+=("--push" "--metadata-file" "$$meta_file" "$$docker_context"); \
		local docker_ret="0"; \
		if "$${docker_cmd[@]}" "$${docker_args[@]}" >&2; then \
			local jq_bin="$(JQ_BIN_FULL)"; \
			local digest=""; \
			if [ -x "$$jq_bin" ]; then \
				digest="$$("$$jq_bin" -r '."containerimage.digest" // empty' "$$meta_file" 2>/dev/null || true)"; \
			fi; \
			__remove_id_file "$$meta_file"; \
			local out_image=""; \
			if [ -n "$$digest" ]; then \
				out_image="$$(__out_full_id_tag "$$digest" "$$tag")"; \
			else \
				echo_warn "cannot extract containerimage.digest from buildx metadata for '$$tag'. Fallback to tag"; \
				out_image="$$tag"; \
			fi; \
			if [ -n "$${RES_TAG_DEST_VAR:-}" ]; then \
				local -n __docker_id_dest="$$RES_TAG_DEST_VAR"; \
				__docker_id_dest="$$out_image"; \
			else \
				echo -n "$$out_image"; \
			fi; \
			echo "" >&2; \
			return 0; \
		else \
			docker_ret="$$?"; \
		fi; \
		__remove_id_file "$$meta_file"; \
		echo_error "docker buildx '$$docker_file' failed with exit code $$docker_ret"; \
		return "$$docker_ret"; \
	fi; \
	local id_file=""; \
	if ! id_file="$$(mktemp -t docker-image-id.XXXXXXXXXX)"; then \
		echo_warn "cannot create temp file for output image id. skip output image id"; \
		id_file=""; \
	fi; \
	if [ -n "$$id_file" ]; then \
		docker_args+=("--iidfile"); \
		docker_args+=("$$id_file"); \
	fi; \
	docker_args+=("$$docker_context"); \
	local docker_ret="0"; \
	if "$${docker_cmd[@]}" "$${docker_args[@]}" >&2; then \
		local out_image=""; \
		out_image="$$(__docker_push_if_set_env "$$tag" "$$id_file")"; \
		docker_ret="$$?"; \
		if [ "$$docker_ret" == "0" ]; then \
			if [ -n "$${RES_TAG_DEST_VAR:-}" ]; then \
				local -n __docker_id_dest="$$RES_TAG_DEST_VAR"; \
				__docker_id_dest="$$out_image"; \
			else \
				echo -n "$$out_image"; \
			fi; \
			echo "" >&2; \
		fi; \
		return "$$docker_ret"; \
	else \
		docker_ret="$$?"; \
	fi; \
	__remove_id_file "$$id_file"; \
	echo_error "docker build '$$docker_file' failed with exit code $$docker_ret"; \
	return "$$docker_ret"; \
}; \
function __consume_docker_file() { \
	local docker_file="$${1:-}"; \
	if [ -z "$$docker_file" ]; then \
		docker_file="$${DOCKER_IMAGE_BUILD_FILE:-}"; \
	fi; \
	if [ -z "$$docker_file" ]; then \
		local default_docker_file="$(__DEFAULT_DOCKER_FILE)"; \
		echo_warn "Docker file not found in args or env DOCKER_IMAGE_BUILD_FILE use '$$default_docker_file' as default"; \
		docker_file="$$default_docker_file"; \
	fi; \
	echo -n "$$docker_file"; \
	return 0; \
}; \
function __consume_docker_context() { \
	local docker_context="$${1:-}"; \
	if [ -z "$$docker_context" ]; then \
		docker_context="$${DOCKER_IMAGE_BUILD_CONTEXT:-}"; \
	fi; \
	if [ -z "$$docker_context" ]; then \
		docker_context="."; \
	fi; \
	echo -n "$$docker_context"; \
	return 0; \
}; \
function __consume_docker_tag() { \
	local should_func="$$1"; \
	local docker_file="$$2"; \
	local tag_consume_func="$${3:-}"; \
	local tag=""; \
	if [[ "$$should_func" == "true" ]]; then \
		if [ -n "$${DOCKER_IMAGE_BUILD_TAG_FUNC:-}" ]; then \
			tag_consume_func="$${DOCKER_IMAGE_BUILD_TAG_FUNC:-}"; \
		fi; \
		if [ -z "$$tag_consume_func" ]; then \
			echo_error "tag consume function not found in args or in env DOCKER_IMAGE_BUILD_TAG_FUNC"; \
			return 255; \
		fi; \
		if ! is_function_declared "$$tag_consume_func"; then \
			echo_error "tag consume function '$$tag_consume_func' is not declared"; \
			return 255; \
		fi; \
		if ! tag="$$("$$tag_consume_func" "$$docker_file")"; then \
			echo_error "tag consume function '$$tag_consume_func' returns error"; \
			return 255; \
		fi; \
		if [ -z "$$tag" ]; then \
			echo_error "tag consume function '$$tag_consume_func' returns empty tag"; \
			return 255; \
		fi; \
	else \
		if [ -z "$$tag_consume_func" ]; then \
			tag_consume_func="$${DOCKER_IMAGE_BUILD_TAG:-}"; \
		fi; \
		if [ -z "$$tag_consume_func" ]; then \
			echo_error "tag not found in args and in env DOCKER_IMAGE_BUILD_TAG"; \
			return 255; \
		fi; \
		tag="$$tag_consume_func"; \
	fi; \
	if [ -z "$$tag" ]; then \
		echo_error "cannot resolve tag from args"; \
		return 255; \
	fi; \
	echo -n "$$tag"; \
	return 0; \
}; \
function docker_build_tag_consume() { \
	local tag_consume_func="$${1:-}"; \
	local build_args_dict_name="$${2:-}"; \
	local labels_dict_name="$${3:-}"; \
	local docker_file="$$(__consume_docker_file "$${4:-}")"; \
	local docker_context="$$(__consume_docker_context "$${5:-}")"; \
	local tag=""; \
	if ! tag="$$(__consume_docker_tag "true" "$$docker_file" "$$tag_consume_func")"; then \
		return 255; \
	fi; \
	__docker_build "$$docker_file" "$$docker_context" "$$tag" "$$build_args_dict_name" "$$labels_dict_name"; \
	return $$?; \
}; \
function docker_build() { \
	local tag="$${1:-}"; \
	local build_args_dict_name="$${2:-}"; \
	local labels_dict_name="$${3:-}"; \
	local docker_file="$$(__consume_docker_file "$${4:-}")"; \
	local docker_context="$$(__consume_docker_context "$${5:-}")"; \
	if ! tag="$$(__consume_docker_tag "false" "$$docker_file" "$$tag")"; then \
		return 255; \
	fi; \
	__docker_build "$$docker_file" "$$docker_context" "$$tag" "$$build_args_dict_name" "$$labels_dict_name"; \
	return $$?; \
}; \
function docker_build_and_push() { \
	local build_func="$$1"; \
	if [[ "$$build_func" != "docker_build" && "$$build_func" != "docker_build_tag_consume" ]]; then \
		echo_error "docker build func '$$build_func' is incorrect should be docker_build or docker_build_tag_consume"; \
		return 255; \
	fi; \
	shift; \
	DOCKER_IMAGE_BUILD_AND_PUSH="true" "$$build_func" "$$@"; \
	return $$?; \
}; \
function get_image_labels() { \
	local image_name="$${1:-}"; \
	local dest_labels_dict="$${2:-}"; \
	if [ -z "$$image_name" ]; then \
		echo_error "cannot get image labels: image name is empty"; \
		return 1; \
	fi; \
	if [ -z "$$dest_labels_dict" ]; then \
		echo_error "cannot get image labels: labels dest dict name is empty"; \
		return 1; \
	fi; \
	if ! is_dict_var "$$dest_labels_dict"; then \
		echo_error "cannot get image labels: labels dest dict '$$dest_labels_dict' is not dict"; \
		return 1; \
	fi; \
	local -n __dest_labels_img="$$dest_labels_dict"; \
	local format='{{range $$k, $$v := .Config.Labels}}{{$$k}}={{$$v}}{{"\n"}}{{end}}'; \
	local out=""; \
	if ! out="$$(docker image inspect --format "$$format" "$$image_name")"; then \
		echo_error "cannot inspect image '$$image_name'"; \
		return 1; \
	fi; \
	local -a __labels_lines=(); \
	split_by_new_line "__labels_lines" "$$out" "trim_spaces"; \
	for line in "$${__labels_lines[@]}"; do \
		if [ -z "$$line" ]; then \
			continue; \
		fi; \
		local -a __label_kv=(); \
		AS_KV=true split_by_eq "__label_kv" "$$line" "trim_spaces"; \
		local k="$${__label_kv[0]}"; \
		local v="$${__label_kv[1]}"; \
		__dest_labels_img["$$k"]="$$v"; \
	done; \
	return 0; \
}; \
function get_containers_with_labels_obj() { \
	local jq_bin="$(JQ_BIN_FULL)"; \
	if [ ! -x "$$jq_bin" ]; then \
		echo_error "jq is not installed"; \
		return 1; \
	fi; \
	local ps_out=""; \
	if ! ps_out="$$(docker ps --format json)"; then \
		echo_error "Cannot run docker ps"; \
		return 1; \
	fi; \
	echo "$$ps_out" | "$$jq_bin" -s 'map({ \
		Names: .Names, \
		ID: .ID, \
		CreatedAt: .CreatedAt, \
		State: .State, \
		HealthStatus: .HealthStatus, \
		Image: .Image, \
		Labels: ( \
			(.Labels // "") \
			| split(",") \
			| map( \
				select(. != "") \
				| split("=") \
				| {(.[0]): (.[1:] | join("="))} \
			) \
			| add // {} \
		) \
	})'; \
	return $$?; \
}; \
function get_containers_by_label() { \
	local l_key="$$1"; \
	local l_val="$${2:-}"; \
	local jq_bin="$(JQ_BIN_FULL)"; \
	if [ ! -x "$$jq_bin" ]; then \
		echo_error "jq is not installed"; \
		return 1; \
	fi; \
	if [ -z "$$l_key" ]; then \
		echo_error "key not passed to get_containers_by_label"; \
		return 1; \
	fi; \
	local containers_out=""; \
	if ! containers_out="$$(get_containers_with_labels_obj)"; then \
		echo_error "cannot extract containers"; \
		return 1; \
	fi; \
	echo "$$containers_out" | "$$jq_bin" --arg lk "$$l_key" --arg lv "$$l_val" 'map(select(.Labels[$$lk] == $$lv))'; \
	return $$?; \
};
endef

# INCLUDE_DOCKER_COMPOSE_UTILS - add next sh functions:
#   get_compose_file - get docker compose file from env COMPOSE_FILE or $(CURDIR)/docker-compose.yaml
#     Arguments: do not take any arguments
#   check_compose_params - prepare general args for run docker compose
#     Get docker compose file with get_compose_file and check it exist.
#     If passed COMPOSE_ENV env, check that file is exist and add --env-file arg
#     If COMPOSE_ENV not exists, print that file is not exist and
#     if passed COMPOSE_ENV_EXAMPLE env, print usage this example file for create COMPOSE_ENV file
#     Arguments:
#       $1 - array name for set args
#   run_compose - run docker compose and returns docker compose exit code.
#     Arguments:
#       $1 - array name for set args, which passed to check_compose_params
#       Another arguments passed to docker compose after general params
#   get_docker_compose_containers - returns json array (returned from get_containers_with_labels_obj) for docker compose file
#     Arguments:
#       $1 - compose file path
#   has_not_docker_compose_containers - returns 0 if docker compose file has not containers
#     Arguments:
#       $1 - compose file path
# Example include:
#   @${INCLUDE_DOCKER_COMPOSE_UTILS} \ - slash is required!
# Can be included multiple times because sh redeclare function without error
define INCLUDE_DOCKER_COMPOSE_UTILS
${INCLUDE_DOCKER_UTILS} \
function get_compose_file() { \
	local compose_file="$${COMPOSE_FILE:-}"; \
	if [ -z "$$compose_file" ]; then \
		compose_file="$(__DEFAULT_COMPOSE_FILE)"; \
	fi; \
	echo -n "$$compose_file"; \
}; \
function check_compose_params() { \
	local run_array_name="$$1"; \
	if [ -z "$$run_array_name" ]; then \
		exit_with_err "run array dest name not passed as first argument"; \
	fi; \
	local compose_file="$$(get_compose_file)"; \
	if [ ! -f "$$compose_file" ]; then \
		exit_with_err "COMPOSE_FILE '$$compose_file' param for run docker compose is not file"; \
	fi; \
	local args_for_pass=( \
		"-f" \
		"$$compose_file" \
	); \
	if [ -n "$${COMPOSE_ENV:-}" ]; then \
		local env_file="$$COMPOSE_ENV"; \
		example_file="$(CURDIR)/example.env"; \
		if [ ! -f "$$env_file" ]; then \
			echo_err "Configuration env file '$$env_file' not found"; \
			if [ -n "$${COMPOSE_ENV_EXAMPLE}" ]; then \
				echo_err "Please copy '$$COMPOSE_ENV_EXAMPLE' to '$$env_file' and configure compose"; \
			fi; \
			exit 1; \
		fi; \
		args_for_pass+=("--env-file"); \
		args_for_pass+=("$$env_file"); \
	fi; \
	local -n __compose_dest_args="$$run_array_name"; \
	for indx in "$${!args_for_pass[@]}"; do \
		__compose_dest_args["$$indx"]="$${args_for_pass[$$indx]}"; \
	done; \
}; \
function run_compose() { \
	local args_arr_name="$$1"; \
	if [ -z "$$args_arr_name" ]; then \
		exit_with_err "docker compose args array name not passed as first argument"; \
	fi; \
	shift; \
	local -n __compose_run_args="$$args_arr_name"; \
	docker compose "$${__compose_run_args[@]}" "$$@"; \
	return $$?; \
}; \
function get_docker_compose_containers() { \
	local compose_file="$$1"; \
	local jq_bin="$(JQ_BIN_FULL)"; \
	if [ ! -x "$$jq_bin" ]; then \
		echo_error "jq is not installed"; \
		return 1; \
	fi; \
	if [ -z "$$compose_file" ]; then \
		echo_error "compose file not passed to get_docker_compose_containers"; \
		return 1; \
	fi; \
	local containers_out=""; \
	if ! containers_out="$$(get_containers_by_label "com.docker.compose.project.config_files" "$$compose_file")"; then \
		echo_error "cannot extract containers for docker compose '$$compose_file'"; \
		return 1; \
	fi; \
	echo "$$containers_out"; \
	return 0; \
}; \
function has_not_docker_compose_containers() { \
	local compose_file="$$1"; \
	local jq_bin="$(JQ_BIN_FULL)"; \
	if [ ! -x "$$jq_bin" ]; then \
		echo_error "jq is not installed"; \
		return 1; \
	fi; \
	if [ -z "$$compose_file" ]; then \
		echo_error "compose file not passed to get_docker_compose_containers"; \
		return 1; \
	fi; \
	local containers_out=""; \
	if ! containers_out="$$(get_docker_compose_containers "$$compose_file")"; then \
		echo_error "cannot extract containers for docker compose '$$compose_file'"; \
		return 1; \
	fi; \
	local c_len="0"; \
	if ! c_len="$$(echo "$$containers_out" | "$$jq_bin" 'length')"; then \
		echo_error "cannot get len of containers for docker compose '$$compose_file'"; \
		return 1; \
	fi; \
	if [[ "$$c_len" == "0" ]]; then \
		return 0; \
	fi; \
	echo_error "Found $$c_len containers for docker compose '$$compose_file':"; \
	if ! echo "$$containers_out" | "$$jq_bin" -r '.[].Names' >&2; then \
		true; \
	fi; \
	return 1; \
};
endef

check/installed/docker: export BIN_NAME = docker
check/installed/docker: ## Check docker is installed
	@$(MAKE) check/installed/bin

check/installed/docker/compose: check/installed/docker ## Check docker compose plugin is installed
	@${INCLUDE_ECHO} \
	if ! docker compose --help > /dev/null 2>&1; then \
		exit_with_err "docker compose plugin is not installed"; \
	fi

##@ Common. Docker multi-arch build 

check/installed/docker/buildx: check/installed/docker ## Check docker buildx plugin is installed
	@${INCLUDE_ECHO} \
	if ! docker buildx version > /dev/null 2>&1; then \
		exit_with_err "docker buildx plugin is not installed"; \
	fi

docker/buildx/install-qemu: check/installed/docker/buildx ## Register QEMU binfmt emulators for multi-arch docker builds
	@##~ BINFMT_IMAGE=IMAGE - binfmt installer image (default: tonistiigi/binfmt)
	@##~ BINFMT_ARCHS=LIST  - architectures to install (default: all)
	@${INCLUDE_ECHO} \
	binfmt_img="$${BINFMT_IMAGE:-tonistiigi/binfmt}"; \
	binfmt_archs="$${BINFMT_ARCHS:-all}"; \
	echo_info "Installing QEMU binfmt handlers ($$binfmt_archs) via $$binfmt_img..."; \
	if ! docker run --privileged --rm "$$binfmt_img" --install "$$binfmt_archs"; then \
		exit_with_err "Failed to install QEMU binfmt handlers"; \
	fi; \
	echo_info "QEMU binfmt handlers installed successfully"

##@ Common. Docker compose run

docker/compose/run: check/installed/docker/compose ## down and up docker compose
	@##~ COMPOSE_FILE=PATH           - docker compose file
	@##~                               Optional. By default, $(CURDIR)/docker-compose.yaml
	@##~ COMPOSE_REMOVE_VOLUMES=true - if passed, remove volumes.
	@##~                               Optional
	@##~ COMPOSE_NOT_DETACH=true     - if passed, run in not detach mode.
	@##~                               Optional
	@##~ COMPOSE_ENV=PATH            - if passed, run compose with --env-file.
	@##~                               Optional
	@##~ COMPOSE_ENV_EXAMPLE=PATH    - if passed, output use this example file for COMPOSE_ENV.
	@##~                               Optional
	@##~ COMPOSE_RUN_TARGET=TARGET   - if passed, output use COMPOSE_RUN_TARGET/stop for stop compose
	@##~                               and COMPOSE_RUN_TARGET/logs for output logs in detach mode.
	@##~                               Optional
	@${INCLUDE_DOCKER_COMPOSE_UTILS} \
	declare -a __run_compose_args=(); \
	check_compose_params "__run_compose_args"; \
	compose_file="$$(get_compose_file)"; \
	down_args=( \
		"down" \
		"-t" \
		"10" \
		"--remove-orphans" \
	); \
	if [ -n "$${COMPOSE_REMOVE_VOLUMES}" ]; then \
		echo_warn "Volumes will removed!"; \
		down_args+=("-v"); \
	fi; \
	if [ -n "$${COMPOSE_ONLY_STOP}" ]; then \
		target_msg_suf="for file '$$compose_file'"; \
		if [ -n "$$COMPOSE_RUN_TARGET" ]; then \
			target_msg_suf="for target $$COMPOSE_RUN_TARGET"; \
		fi; \
		if ! run_compose "__run_compose_args" "$${down_args[@]}"; then \
			exit_with_err "Cannot stop docker compose $$target_msg_suf"; \
		fi; \
		echo_info "Compose stopped $$target_msg_suf"; \
		exit 0; \
	else \
		run_compose "__run_compose_args" "$${down_args[@]}" || true; \
	fi; \
	up_args=( \
		"up" \
		"--wait-timeout" \
		"30" \
		"--timestamps" \
		"--pull" \
		"missing" \
	); \
	if [ -z "$${COMPOSE_NOT_DETACH}" ]; then \
		up_args+=("-d"); \
	fi; \
	if ! run_compose "__run_compose_args" "$${up_args[@]}"; then \
		exit_with_err "Cannot up docker compose for '$$compose_file'"; \
	fi; \
	if [ -z "$${COMPOSE_NOT_DETACH}" ]; then \
		env_file_arg=""; \
		if [ -n "$${COMPOSE_ENV:-}" ]; then \
			env_file_arg=" --env-file $$COMPOSE_ENV"; \
		fi; \
		echo_info "Docker compose up for file '$$compose_file' in detach mode"; \
		echo_info "For see logs use:"; \
		echo_info "  docker compose -f "$$compose_file"$${env_file_arg} logs -t"; \
		if [ -n "$${COMPOSE_RUN_TARGET:-}" ]; then \
			echo_info "or:"; \
			echo_info " make $${COMPOSE_RUN_TARGET}/logs"; \
		fi; \
		echo_info "For stop use:"; \
		echo_info "  docker compose -f "$$compose_file"$${env_file_arg} down"; \
		if [ -n "$${COMPOSE_RUN_TARGET:-}" ]; then \
			echo_info "or:"; \
			echo_info " make $${COMPOSE_RUN_TARGET:-YOUR_RUN_TARGET_SUFFIX}/stop"; \
		fi; \
	fi

docker/compose/stop: export COMPOSE_ONLY_STOP = true
docker/compose/stop: docker/compose/run ## stop docker compose
	@##~ COMPOSE_FILE=PATH           - docker compose file
	@##~                               Optional. By default, $(CURDIR)/docker-compose.yaml
	@##~ COMPOSE_ENV=PATH            - if passed, run compose with --env-file.
	@##~                               If you pass COMPOSE_ENV to docker/compose/run should passed
	@##~                               Optional
	@##~ COMPOSE_REMOVE_VOLUMES=true - if passed, remove volumes.
	@##~                               Optional
	@${INCLUDE_DOCKER_COMPOSE_UTILS} \
	if ! has_not_docker_compose_containers "$$COMPOSE_FILE"; then \
		exit_with_err "Compose '$$COMPOSE_FILE' was not stop"; \
	fi

docker/compose/logs: check/installed/docker/compose ## show logs for docker compose
	@##~ COMPOSE_FILE=PATH - docker compose file
	@##~                     Optional. By default, $(CURDIR)/docker-compose.yaml
	@##~ COMPOSE_ENV=PATH  - if passed, run compose with --env-file.
	@##~                     If you pass COMPOSE_ENV to docker/compose/run should passed
	@##~                     Optional
	@##~ FOLLOW=true       - if passed, follow logs.
	@##~                     Optional
	@##~ NO_TIMES=true     - if passed, no print timestamps.
	@##~                     Optional
	@##~ SERVICE=NAME      - if passed, output logs only for passed service NAME.
	@##~                     Also, no output log prefix.
	@##~                     Optional
	@##~ SINCE=RELATIVE    - if passed, output last logs from relative timestamp
	@##~                     Can be 1s for seconds, 1m for minutes
	@##~                     Optional
	@##~ LAST=LINES_NUM    - if passed, output last numbers of logs
	@##~                     Optional
	@${INCLUDE_DOCKER_COMPOSE_UTILS} \
	__logs_compose_args=(); \
	check_compose_params "__logs_compose_args"; \
	args=( \
		"logs" \
	); \
	if [ -z "$${NO_TIMES:-}" ]; then \
		args+=("-t"); \
	fi; \
	if [ -n "$${FOLLOW:-}" ]; then \
		args+=("-f"); \
	fi; \
	if [ -n "$${LAST:-}" ]; then \
		args+=( \
			"-n" \
			"$$LAST" \
		); \
	fi; \
	if [ -n "$${SINCE:-}" ]; then \
		args+=( \
			"--since" \
			"$$SINCE" \
		); \
	fi; \
	if [ -n "$${SERVICE:-}" ]; then \
		args+=("--no-log-prefix"); \
		args+=("$$SERVICE"); \
	fi; \
	run_compose "__logs_compose_args" "$${args[@]}"

.PHONY: check/installed/docker check/installed/docker/compose check/installed/docker/buildx docker/buildx/install-qemu docker/compose/run docker/compose/stop docker/compose/logs
