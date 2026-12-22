# common

Common makefiles includes for another Makefile and target repos

## Dependencies

Should be installed:
- `bash` >= 4.2
- `make`
- `awk`. For MacOS should installed `gawk`
- `curl` - it needs for download dependencies. By default, targets that needs curl
   check that its installed
- `find`. For MacOS should installed `gfind`
- `tar`. For MacOS should installed `gtar`
- now we support only `Linux` and `MacOS` on `x86` and `ARM` 64-bits.

### Bash caveats
By default, includes use `bash` as shell consumed with `/usr/bin/env bash`.

#### Alpine

If you are using `alpine` containers, you should install bash with next command:

```sh
apk update && apk add --no-cache bash
```

By default, `alpine` does not contains bash.

#### MacOS

MacOS install old bash version `3.2.x` by default.
It is not support many features like associative arrays.
You should install bash (for example with [brew](http://brew.sh/)):

```bash
brew install bash
```

Another deps can be installed with:

```bash
brew install curl
brew install gawk
brew install findutils
brew install gnu-tar
```

## Install

### Manual

You can copy all files in your own repo (for example in subdir `makefile-common`) 
and include in root Makefile in the next way:

```Makefile
include $(CURDIR)/makefile-common/include.mk.inc
```

### As submodule

Add submodule:

```bash
git submodule add git@github.com:makefile-inc/common.git makefile-common
```

Checkout to target version:

```bash
pushd .
cd makefile-common
git fetch -a && git checkout v0.30.0
popd
```

Include in root Makefile in the next way:

```Makefile
include $(CURDIR)/makefile-common/include.mk.inc
```

**WARNING! If you use submodule and github actions, add to checkout action checkout submodules `submodules: "recursive"`, like:**
```yaml
...
    steps:
      - &checkout_step
        name: Checkout
        uses: actions/checkout@v6.0.2
        with:
          fetch-depth: 0
          submodules: "recursive"
          ref: ${{ github.event.pull_request.head.sha }}
...
```

## Update as submodule

```bash
make common/git/submodule/upgrade SUBMODULE_DIR="makefile-common" CHECKOUT_TO="v0.30.0"
```

or to latest tag:

```bash
make common/git/submodule/upgrade/latest SUBMODULE_DIR="makefile-common"
```

or manually:

```bash
pushd .
cd makefile-common
git fetch -a && git checkout v0.30.0
popd
```

## Post install/update

Please add to `.gitignore` all entries from this repository `.gitignore`.

and run `make common/git/check/gitignore GITIGNORES_WITH_REQUIRED_RULES=makefile-common/.gitignore`.

Because targets generate some files which do not commit to git repo.

## Pre-definitions

Includes contain some variables and make definitions.

## No print directories

Because includes uses recursive make calls 00-common.mk add `--no-print-directory` argument:

```Makefile
MAKEFLAGS += --no-print-directory
```

### Variables

Now includes files in `common` repo contains next predefined variables:
- `BINARIES_PATH` - dir to store local helper binaries. By default `$(CURDIR)/.bin`.
  Can be redeclared with `SET_BINARIES_PATH` variable.
  Also, includes add this path to `PATH` env when running make. 
- Color variables, using for color output in terminal:
  - `RED_COLOR`    - ${\color{red}red}$
  - `GREEN_COLOR`  - ${\color{green}green}$
  - `YELLOW_COLOR` - ${\color{yellow}yellow}$
  - `CYAN_COLOR`   - ${\color{cyan}cyan}$
  - `BOLD_COLOR`   - **bold**
  - `NO_COLOR`     - end coloring output.

  Can be used in Make file like:

  ```Makefile
  error:
  	echo -e "${RED_COLOR}Error!!!${NO_COLOR}"; \
  	exit 1; \
  ```
- `OS_LINUX` - linux (can be used with `OS_CALCULATED`)
- `OS_MACOS` - darwin (can be used with `OS_CALCULATED`)
- `ARCH_AMD` - amd64  (can be used with `ARCH_CALCULATED`)
- `ARCH_ARM` - arm64   (can be used with `ARCH_CALCULATED`)
- `ARCH_CALCULATED` - result of command `uname -m` architecture (like `amd64`, `arm64`)
- `OS_CALCULATED` - OS name `linux` or `darwin` for MacOS
- `AWK_BIN` - awk binary name. For linux `awk`, for MacOS `gawk`
- `FIND_BIN` - `find` binary name. For linux `find`, for MacOS `gfind`
- `TAR_BIN` - tar binary name. For linux `tar`, for MacOS `gtar`
- `JQ_BIN_FULL` - full path to local installed [jq](https://github.com/jqlang/jq)
- `YQ_BIN_FULL` - full path to local installed [yq](https://github.com/mikefarah/yq)
- `BUILD_PATH` - directory to output builds (by default `$(CURDIR)/.build`). Can be redeclared with `SET_BUILD_PATH`
- `RELEASE_PATH` - directory to output release artifacts (by default `$(CURDIR)/.release`). Can be redeclared with `SET_RELEASE_PATH`
- `GET_GIT_FILES_SEPARATOR` - separator for returned string with list files path in `get_git_changed_files` util (see `INCLUDE_GIT_OPS` below).  

### Definitions

#### Callable

Next definitions can call in makefile with `$(shell $(call ...))` or `$(call ...)`:
- `CHECK_BINARY` - check that local binary installed and have target version.

  Params:
  - `$(1)` - binary name in `BINARIES_PATH` dir.
  - `$(2)` - binary argument for consume current binary version.
  - `$(3)` - target binary version, that will grep from version call.

  When def called with shell, prepared script returns none-zero code
  if binary not installed or not have target version.

  Example:
  ```Makefile
  install/my-bin: bin check/installed/curl
  	$(shell $(call CHECK_BINARY,my-bin,--version,0.1.0))
		@if [ "$(.SHELLSTATUS)" -ne 0 ]; then \
			set -Eeuo pipefail; \
			dest="$(BINARIES_PATH/my-bin)"; \
			echo -e "${GREEN_COLOR}Install my-bin to $$dest${NO_COLOR}"; \
			curl ...; \
			chmod +x "$$dest"; \
		fi
   ```
- `RUN_WITH_CLEANUP` - run target and call another targets after run first (with or without error).

  Params:
   - `$(1)` - target for run.
   - `$(2)` - cleanup target.

  Example:
  ```Makefile
  test/run-with-cleanup/ok:
		@$(call RUN_WITH_CLEANUP,test/sleep-exec-ok,test/cleanup/run)

  test/run-with-cleanup/fail:
		@$(call RUN_WITH_CLEANUP,test/sleep-exec-fail,test/cleanup/run)
  ```

#### Scripts definitions

This definitions can be used inside makefile targets as makefile variables, like:
```Makefile
do/some:
	@out="$$(${DEFINITION} "param1" "param2")"; \
	echo "$$out"
```

- `NOW_MICROSECONDS` - call date and return to stdout current unix-time with microseconds.
   No params. Usefully with `HUMAN_DURATION_MICROSECONDS`.
- `HUMAN_DURATION_MICROSECONDS` output duration microseconds in human way.

   Params:
   - `$1` - start microseconds unix-time (can get with `NOW_MICROSECONDS`)
   - `$2` - end microseconds unix-time (can get with `NOW_MICROSECONDS`)

   Output can be like:

   ```
   00.001000s
   01.001103s
   01m 41.001103s
   27h 48m 21.001103s
   ```

  Example:
  ```MakeFile
  test/duration:
		@start="$$(${NOW_MICROSECONDS})"; \
		sleep 2; \
		end="$$(${NOW_MICROSECONDS})"; \
		dur="$$(${HUMAN_DURATION_MICROSECONDS} "$$start" "$$end")"; \
		echo "Duration $$dur"  
  ```
- `RUN_WITH_DURATION` - call another target, calculate duration time and print duration.
  Warning! Because whe use call another bins in bash duration of target can little different 
  from run standalone.

  Params:
  - `$1` - makefile target
  - `$2` - human name of target for print.

  If target exit with zero code duration will print with green color, otherwise with red.
  
  Example:
  ~~~MakeFile
  test/sleep-exec-ok:
		@sleep 2; \
		exit 0
  test/run-with-duration/ok:
		@${RUN_WITH_DURATION} "test/sleep-exec-ok" "Do with ok"
  ~~~

  Example outputs:

  $ make test/run-with-duration/ok

  ${\color{green}Do \space with \space ok \space 02.023318s}$

    
  $ make test/run-with-duration/fail

  ${\color{red}Do \space with \space fail \space 02.023318s}$

#### Utils bash-functions includes

Next definitions add bash functions definitions, which can cal in one line bash targets, like:
```Makefile
_test/echo:
	@${INCLUDE_ECHO} \
	echo_info "Done"; \
	echo_warn "Warn"; \
	echo_err "Error!"
```

**WARNING! When use definition you SHOULD use `\` in the end of line for prevent break one-line script!**

Next definitions can be included multiple times because sh redeclare function without error.

- `INCLUDE_ECHO` - add next sh functions:
    - `echo_err`      - print to stderr first argument with red color
    - `echo_error`    - alias for `echo_err`
    - `echo_info`     - print to stderr first argument with green color
    - `echo_warn`     - print to stderr first argument with yellow color
    - `exit_with_err` - print to stderr first argument with red color 
                        and exit with non-zero exit code (default 1, maybe passed  with second arg)

  Example:
  ```Makefile
  include *.mk
  test/echo:
		@${INCLUDE_ECHO} \
		echo_info "Done"; \
		echo_warn "Warn"; \
		echo_err "Error!";
  test/error_exit_default:
		@${INCLUDE_ECHO} \
		exit_with_err "Fail!"
  test/error_exit:
		@${INCLUDE_ECHO} \
  	exit_with_err "Fail!" 3
  ```
- `INCLUDE_BASH` - add next sh functions:
  - `is_function_declared` - check function is declared
    
    Arguments:
    - `$1` - func name
  - `is_array_var` - check that passed var name is array
    
    Arguments:
    - `$1` - var name
  - `is_dict_var`  - check that passed var name is dict
  
    Arguments:
    - `$1` - var name
- `INCLUDE_SPLIT` - **WARNING! DEPRECATED!**
   
   **All functions move to `INCLUDE_STRINGS`**
   
   **For backward compatibility includes `INCLUDE_STRINGS`**

- `INCLUDE_STRINGS` - add next sh functions:
    - `append_str_with_separator` - append string to end with separator prefix and return.
      If append only one string, prefix will not add.

      End of string always does not contains separator.

      If append string is empty, return passed string.

      If string for add is empty append string without separator.

      Arguments:
      - `$1` - separator, can be empty
      - `$2` - string for add
      - `$3` - append string
      - `$4` - pass not empty string if you want add separator even if append string is empty
        
        Optional.
    - `append_str_with_new_line - call `append_str_with_separator` with new line separator.

      Arguments:
      - `$1` - string for add
      - `$2` - append string
    - `shift_str_on` - split string by new line and add prefix (shift) for each line.

      Arguments:
      - `$1` - string to append prefix (shift)
      - `$2` - count of prefixes to add. if not passed or empty will 1
      - `$3` - prefix to add. if not passed or empty will use one space prefix
    - `shift_str_on_tab` - call shift_str_on with tab prefix.

      Arguments:
      - `$1` - string to append prefix (shift)
      - `$2` - count of prefixes to add. if not passed or empty will 1
    - `escape_re_str` - escape string as regexp string (to pass to grep).

      Arguments:
      - `$1` - string to escape.
    - `trim_spaces_left` - trim whitespaces from left.

      Arguments:
      - `$1` - string to trim
    - `trim_spaces_right` - trim whitespaces from right.

      Arguments:
      - `$1` - string to trim
    - `trim_spaces` - trim whitespaces from right and left.

      Arguments:
      - `$1` - string to trim
    - `split_by` - split string by separator to global array.

      Arguments:
      - `$1` - separator (can be multi-character)
      - `$2` - name of destination array variable
      - `$3` - string to split
      - `$4` - function name to transform all values (like `trim_spaces`). got string argument and returns string. 
        Optional

      Also, can be passed next envs:
      - `AS_KV=true` - split by first separator inclusion. In this case to destination array
         will write key (first separator inclusion) by 0 index, another as value by 1 index.
         
         **WARNING!** If no separator found, value will be empty, and entire string as key.
         
         **WARNING!** In this case transform function will apply to value only.
    - `split_by_comma` - split string by comma-separator to global array.

      Arguments:
      - `$1` - name of destination array variable
      - `$2` - string to split
      - `$3` - function name to transform all values (like `trim_spaces`). got string argument and returns string. 
        
        Optional

      Also, can be passed next envs:
      - `AS_KV=true` - split by first separator inclusion. In this case to destination array
         will write key (first separator inclusion) by 0 index, another as value by 1 index.
         
         **WARNING!** If no separator found, value will be empty, and entire string as key.
         
         **WARNING!** In this case transform function will apply to value only.
    - `split_by_space` - split string by space-separator to global array.

      Arguments:
      - `$1` - name of destination array variable
      - `$2` - string to split
      - `$3` - function name to transform all values (like `trim_spaces`). got string argument and returns string. 
      
        Optional

      Also, can be passed next envs:
      - `AS_KV=true` - split by first separator inclusion. In this case to destination array
         will write key (first separator inclusion) by 0 index, another as value by 1 index.
         
         **WARNING!** If no separator found, value will be empty, and entire string as key.
         
         **WARNING!** In this case transform function will apply to value only.
    - `split_by_new_line` - split string by new-line-separator to global array.

      Arguments:
      - `$1` - name of destination array variable
      - `$2` - string to split
      - `$3` - function name to transform all values (like `trim_spaces`). got string argument and returns string. 
      
        Optional.

      Also, can be passed next envs:
      - `AS_KV=true` - split by first separator inclusion. In this case to destination array
         will write key (first separator inclusion) by 0 index, another as value by 1 index.
         
         **WARNING!** If no separator found, value will be empty, and entire string as key.
         
         **WARNING!** In this case transform function will apply to value only.
  
  Example:
  ```Makefile
  include *.mk

  _test/append-str-with:
		@${INCLUDE_STRINGS} \
		empty=""; \
		empty="$$(append_str_with_separator "|" "$$empty" "first")"; \
		echo "Empty after add first: '$$empty'"; \
		empty="$$(append_str_with_separator "|" "$$empty" "second")"; \
		echo "Empty after add second: '$$empty'"; \
		empty="$$(append_str_with_separator "|" "$$empty" "third")"; \
		echo "Empty after add third: '$$empty'"; \
		not_empty="not empty"; \
		not_empty="$$(append_str_with_separator " | " "$$not_empty" "first")"; \
		echo "Not empty after add first: '$$not_empty'"; \
		not_empty="$$(append_str_with_separator " | " "$$not_empty" "second")"; \
		echo "Not empty after add second: '$$not_empty'"; \
		not_empty="$$(append_str_with_separator " | " "$$not_empty" "third")"; \
		echo "Not empty after add third: '$$not_empty'"; \
		empty_with_empty_add=""; \
		empty_with_empty_add="$$(append_str_with_separator "; " "$$empty_with_empty_add" "")"; \
		echo "Empty with empty add - add empty string: '$$empty_with_empty_add'"; \
		empty_with_empty_add="$$(append_str_with_separator "; " "$$empty_with_empty_add" "first")"; \
		echo "Empty with empty add - after add first: '$$empty_with_empty_add'"; \
		empty_with_empty_add="$$(append_str_with_separator "; " "$$empty_with_empty_add" "")"; \
		echo "Empty with empty add - second empty: '$$empty_with_empty_add'"; \
		empty_with_empty_add="$$(append_str_with_separator "; " "$$empty_with_empty_add" "second")"; \
		echo "Empty with empty add - add second: '$$empty_with_empty_add'"; \
		append_new_line=""; \
		append_new_line="$$(append_str_with_new_line "$$append_new_line" "")"; \
		echo "Append with new line - add empty: '$$append_new_line'"; \
		append_new_line="$$(append_str_with_new_line "$$append_new_line" "first str")"; \
		echo "Append with new line - add first str: '$$append_new_line'"; \
		append_new_line="$$(append_str_with_new_line "$$append_new_line" "second str")"; \
		echo "Append with new line - add second str: '$$append_new_line'"

  _test/shift-str-on:
		@${INCLUDE_STRINGS} \
		new_line=$$'\n'; \
		one_string="one string"; \
		one_string="$$(shift_str_on "$$one_string" "5" " ")"; \
		echo "One string: '$$one_string'"; \
		two_strings="first string$${new_line}second string"; \
		two_strings="$$(shift_str_on "$$two_strings" "1" " - ")"; \
		echo "Two strings: '$$two_strings'"; \
		three_strings="first string$${new_line}second string$${new_line}third string"; \
		three_strings="$$(shift_str_on "$$three_strings" "1" "** ")"; \
		echo "three strings:"; \
		echo "$$three_strings"; \
		three_strings="$$(shift_str_on_tab "$$three_strings" "2")"; \
		echo "three strings after shift on 2 tabs:"; \
		echo "$$three_strings"

  _test/escape-re:
  	@${INCLUDE_STRINGS} \
  	${INCLUDE_ECHO} \
  	not_need="test str"; \
  	for_escape="\$$var {input} [test-str] (**OOP**) \\do | not_do + ^HOME^ ."; \
  	escaped_not_need="$$(escape_re_str "$$not_need")"; \
  	escaped_for_escape="$$(escape_re_str "$$for_escape")"; \
  	echo_info "Escape re '$$not_need': '$$escaped_not_need'"; \
  	echo_info "Escape re '$$for_escape': '$$escaped_for_escape'"
    test/trim:
  	@${INCLUDE_STRINGS} \
  	b="$$(trim_spaces $$'\n  \t\n\t   from begin')"; \
  	e="$$(trim_spaces $$'from end\n  \t\n\t  ')"; \
  	m="$$(trim_spaces $$'\n  \t\n\tin middle\n  \t\n\t  ')"; \
  	n="$$(trim_spaces "no trim")"; \
  	echo "'$$b'";\
  	echo "'$$e'";\
  	echo "'$$m'";\
  	echo "'$$n'"
  test/split:
  	@${INCLUDE_STRINGS} \
  	function print_arr() { \
  		local function_array=("$$@"); \
  		if [ "$${#function_array[@]}" -eq 0 ]; then \
  			echo "Got empty array"; \
  			return; \
  		fi; \
  		for item in "$${function_array[@]}"; do \
    			echo "Value: '$$item'"; \
    	done; \
  	}; \
  	function own_transform_fun() { \
  		echo -n "transformed: '$${1:-}'"; \
  	}; \
  	comma="a,b c,d"; \
  	split_by_comma "comma_arr" "$$comma"; \
  	echo "Comma-separated:"; \
  	print_arr "$${comma_arr[@]}"; \
  	new_line=$$'Hello with\n Name'; \
  	split_by_new_line "new_line_arr" "$$new_line"; \
  	echo "New line-separated:"; \
  	print_arr "$${new_line_arr[@]}"; \
  	spaces=$$'val ba bbval\nccc'; \
  	split_by_space "spaces_arr" "$$spaces"; \
  	echo "Spaces-separated:"; \
  	print_arr "$${spaces_arr[@]}"; \
  	own=$$'val ba. bbval\nccc'; \
  	split_by '.' "own_arr" "$$own"; \
  	echo "Dot-separated:"; \
  	print_arr "$${own_arr[@]}"; \
  	multi=$$'val ba\n b|||bval|||ccc'; \
  	split_by '|||' "multi_arr" "$$multi"; \
  	echo "Multi-separated:"; \
  	print_arr "$${multi_arr[@]}"
  	print_arr "$${multi_arr[@]}"; \
  	empty=""; \
  	split_by_comma "empty_arr" "$$empty"; \
  	echo "Empty:"; \
  	print_arr "$${empty_arr[@]}"; \
  	trim_left=$$'a, b b,,  c,\n d ,e f,'; \
  	split_by_comma "trim_left_arr" "$$trim_left" "trim_spaces_left"; \
  	echo "Transform trim left:"; \
  	print_arr "$${trim_left_arr[@]}"; \
  	trim_right=$$'a ,b b ,  c  ,d \n,e f'; \
  	split_by_comma "trim_right_arr" "$$trim_right" "trim_spaces_right"; \
  	echo "Transform trim right:"; \
  	print_arr "$${trim_right_arr[@]}"; \
  	trim_all=$$' a , b b ,  c,\n d \n,e f,g '; \
  	split_by_comma "trim_all_arr" "$$trim_all" "trim_spaces"; \
  	echo "Transform trim all:"; \
  	print_arr "$${trim_all_arr[@]}"; \
  	trim_all_empty=""; \
  	split_by_comma "trim_all_empty_arr" "$$trim_all_empty" "trim_spaces"; \
  	echo "Transform trim all empty:"; \
  	print_arr "$${trim_all_empty_arr[@]}"; \
  	transform_own="a||b c|| de||g"; \
  	split_by "||" "transform_own_arr" "$$transform_own" "own_transform_fun"; \
  	echo "Transform own:"; \
  	print_arr "$${transform_own_arr[@]}"; \
  	print_arr "$${transform_own_arr[@]}"; \
  	eq_str="key=v1=v_part="; \
  	AS_KV="true" split_by_eq "eq_kv" "$$eq_str"; \
  	echo "Transform eq as kv:"; \
  	print_arr "$${eq_kv[@]}"; \
  	split_by_eq "eq_arr" "$$eq_str"; \
  	echo "Transform eq:"; \
  	print_arr "$${eq_arr[@]}"; \
  	AS_KV="true" split_by '|||' "multi_arr_kv" "$$multi"; \
  	echo "Multi-separated as kv:"; \
  	print_arr "$${multi_arr_kv[@]}"
  ```
- `INCLUDE_MAKE_HELP` - add next sh functions:
  - `out_help_for_file` - output help for Makefile file.
    Arguments:
     - `$1` - Makefile file path.
   
  Add next variables:
  - `CURRENT_MAKEFILE_PATH` - current run Makefile (not absolute)
  - `CURRENT_MAKEFILE_PATH_FULL` - current run Makefile (absolute path)

- `INCLUDE_FS_CONSUME` - add next sh functions (`INCLUDE_ECHO` and `INCLUDE_STRINGS` also included):
  - `toggle_globs` - enable/disable next globs params `dotglob` `nullglob` `globstar`.

     Returns `255` code if error.

     Arguments:
     - `$1` - if `on` - enable globs, otherwise - disable
  - `is_glob` - check passed string is glob string.

     Returns `non-zero` if not glob.

     Arguments:
     - `$1` - string to check
  - `do_in_dir` - cd to dir and do function, after call returns to current dir.

     Function output will output as result of function.

     Returns `255` code if has internal error

     Otherwise, returns return code from function.

     Arguments:
     - `$1`  - dir to cd
     - `$2`  - function to call
     - `...` - another arguments will passed to function started from **second** arg, first argument is dir path.
  - `foreach_dir_by_glob` - call function for each file found by glob.

     Returns `255` exit code if has internal error.

     **Warning!** If you need to find all files in dir and sub dirs,
     pass glob with prefix `./**/`

     If no any files not found, return 0.
     
     Passed function can return next return codes:
       - `255` - will continue foreach, but `foreach_dir_by_glob` returns `1` return code.
          Useful if need fail, but check all files. 
       - `254` - will continue foreach, but `foreach_dir_by_glob` returns `zero` return code.
          Useful if need skip some files. 
       - `[1-253]` - immediately return from function with returned error code.

     **Warning!** globs is enabled due to call function.
 
     Arguments:
     - `$1`  - if passes non empty string, will cd to directory and returns to current dir after call
     - `$2`  - glob to find files
     - `$3`  - function to call
     - `...` - another arguments will passed to function started from **second** arg, first argument is file path.

     Also, you can set `NO_WARN=true` for suppress warnings.
  
  - `dir_is_empty` - check dir is empty, returns `0` if empty, returns `1` if not.  
    
    Returns `255` code if has internal error (passed arg is empty or not dir)

    Arguments:
      - `$1`  - dir for check
  
  Example:
  ```Makefile
  include *.mk

  _test/glob:
		@${INCLUDE_FS_CONSUME} \
		if is_glob "*.c?p"; then \
			echo "Is glob!"; \
		fi; \
		if ! is_glob "./app"; then \
			echo "Is not glob!"; \
		fi

  _test/fs-utils: _test/glob
		$(MAKE) install/jq
		@${INCLUDE_FS_CONSUME} \
		function echo_file_with_prefix() { \
			if [[ "$${1}" != "00-common.mk" ]]; then \
				echo "[$${2}] Find file $${1}"; \
				return 0; \
			fi; \
			return 254; \
		}; \
		function echo_file_with_prefix_fail() { \
			if [[ "$${1}" != "00-common.mk" ]]; then \
				echo "[$${2}] Find fail file $${1}"; \
				return 0; \
			fi; \
			return 255; \
		}; \
		function echo_file_with_prefix_fail_fast() { \
			if [[ "$${1}" != "03-versions.mk" ]]; then \
				echo "[$${2}] Find file $${1}"; \
				return 0; \
			fi; \
			echo_err "found fail fast file!"; \
			return 1; \
		}; \
		if foreach_dir_by_glob "" "*.mk" echo_file_with_prefix "ok"; then \
			echo ""; \
			echo_info "foreach_dir_by_glob ok!"; \
		fi; \
		echo ""; \
		if ! foreach_dir_by_glob "" "*.mk" echo_file_with_prefix_fail "fail"; then \
			echo ""; \
			echo_info "foreach_dir_by_glob failed!"; \
		fi; \
		echo ""; \
		if ! foreach_dir_by_glob "" "*.mk" echo_file_with_prefix_fail_fast; then \
			echo ""; \
			echo_info "foreach_dir_by_glob failed fast!"; \
		fi; \
		echo ""; \
		function ls_dir_ok() { \
			echo "ls dir $${1}:"; \
			if ! ls -lh "$${1}"; then \
				echo_warn "ls failed but skipped"; \
			fi; \
			return 0; \
		}; \
		function ls_dir_fail_with_prefix() { \
			echo "[$${2}] ls dir fail $${1}:"; \
			if ! ls -lh "$${1}"; then \
				echo_warn "ls failed but skipped"; \
			fi; \
			echo "error return"; \
			return 1; \
		}; \
		if do_in_dir "$(BINARIES_PATH)" ls_dir_ok; then \
			echo ""; \
			echo_info "do_in_dir ok!"; \
		fi; \
		if ! do_in_dir "$(BINARIES_PATH)" ls_dir_fail_with_prefix "fail prefix"; then \
			echo ""; \
			echo_info "do_in_dir failed!"; \
		fi

  ```
- `INCLUDE_GIT_OPS` - add next sh function (`INCLUDE_ECHO` and `INCLUDE_STRINGS` also included):
  - `is_git_repo_has_not_changes` - returns `1` if git repo **has** diff (uncommit changes).

    Returns `255` code if has internal error. 
  - `get_git_changed_files` - returns `1` and echo list of files have changes in one string separated by `$(GET_GIT_FILES_SEPARATOR)`.

    Returns `255` code if has internal error.

    Returns `zero` code if git repo has not changes.

    Arguments:
    - `$1` - if passed `true` also new files will returned
    - `$2` - comma-separated grep patterns files to check diff. Optional 
      otherwise check all files.
    - `$3` - comma-separated grep patterns files to skip check diff. Optional 
       otherwise check all files.
    - `$4` - get diff with passed git ref. Optional.
       If not passed, do diff with current git repo state.
  - `is_repo_detach_head` - returns `0` ret code if repo has detach head (on tag or commit).

    Returns `255` code if has internal error (git status failed), 
    otherwise repo has not detach head (on branch).
    
    Arguments: do not take any arguments.
  - `is_git_dir_submodule_dir` - check is passed path is git submodule dir
 	  
    Returns `0` if submodule, `1` otherwise not.

 	  Returns `255` code if has internal error:
    - path not passed
    - path is absolute path
    - path contains parents (start with `..`) 
    - path is not dir
    
    Arguments:
    - `$1` - dir for check
  - `repo_has_submodules` - check git repo (current dir) has submodules.
    
    Returns `0` if has submodules, `1` otherwise not.

 	  Arguments: do not take any arguments.
  - `repo_get_latest_tag` - get latest git tag in current dir. Find latest with `sort -V` (version sort)
    
    Returns `1` if got empty tag (not found tag).

    Returns `255` if internal error.

 	  Arguments: do not take any arguments.

  Example:
  ```Makefile
  include *.mk

  repo-has-diff:
		@${INCLUDE_GIT_OPS} \
		if ! is_git_repo_has_not_changes; then \
			exit 1; \
		fi;
   echo-has-diff:
		@${INCLUDE_GIT_OPS} \
		diffed_files_str=""; \
		if diffed_files_str="$$(get_git_changed_files "$$with_new_files" "$$files_check" "$$files_skip")"; then \
			exit 0; \
		else \
			ret_code="$$?"; \
			if [[ "$$ret_code" == "255" ]]; then \
				exit_with_err "Has internal error ^^^"; \
			fi; \
		fi; \
		diffed_files=(); \
		split_by "$(GET_GIT_FILES_SEPARATOR)" "diffed_files" "$$diffed_files_str"; \
		msg="$${HAS_DIFF_MSG:-}"; \
		if [ -n "$$msg" ]; then \
			exit_with_err "$$msg"; \
		fi; \
		echo_err "Files changed:"; \
		for chn_f in "$${diffed_files[@]}"; do \
			echo_err "  $$chn_f"; \
		done; \
		exit 1
  ```
- `INCLUDE_MAKEFILE_GIT_MODULE` - add next sh functions:
  - `update_submodule_to_latest` - upgrade submodule with `common/git/submodule/upgrade`
    If `common/git/submodule/upgrade` failed - exit with error.

    Arguments:
    - `$1` - dir from makefile, can be full
    - `$2` - default submodule dir, should relative
    - `$3` - checkout ref, if not passed or empty - checkout to latest tag

  Example:
  ```Makefile
  include *.mk
  upgrade-submodule:
    @${INCLUDE_MAKEFILE_GIT_MODULE} \
    update_submodule_to_latest "$(_INC_MK_COMMON_ROOT_DIR)" "makefile-common" "$${CHECKOUT_TO:-}"
  ```
- `INCLUDE_CHECK_BINARY` - add next sh function (`INCLUDE_ECHO` also included):
    - `check_binary` - check that binary is exists in `BINARIES_PATH` and executable and have correct version.

      Arguments:
      - `$1` - binary name without path
      - `$2` - version argument for binary for extract version
      - `$3` - version to check. Function uses grep for match version

      If binary present and executable and have correct version returns zero code, otherwise - `1`, invalid args - `2`.
    - `check_and_download_bin` - check that binary is exists in `BINARIES_PATH` and executable and have correct version
      if not - download.

      Arguments:
      - `$1` - url to download. Can be contains next string for substitution
        - `@BIN_VER@ ` - replace to version passed via `$3`
        - `@BIN_OS@`   - replace to calculated os name `$(OS_CALCULATED)` (linux or darwin) 
        - `@BIN_ARCH@` - replace to calculated os name `$(ARCH_CALCULATED)` (amd64 or arm64) 
      - `$2` - binary name without path (can be passed with env `INSTALL_BIN_NAME`)
      - `$3` - version argument passed in binary for extract version (can be passed with env `INSTALL_BIN_VERSION_ARG`)
      - `$4` - version to check. Function uses grep for match version (can be passed with env `INSTALL_BIN_VERSION`)

      If binary present and executable and have correct version returns zero code, otherwise - 1, invalid args - 2
    - `check_and_get_bin` - check that binary is exists in `BINARIES_PATH` and executable and have correct version
      if not - call passed function for get binary.

      Arguments:
      - `$1` - function name for get binary. Function pass next args to get function
        - `$1` - version of binary
        - `$2` - arch (amd64 or arm64)
        - `$3` - os (linux or darwin) 
        - `$4` - binary name only 
        - `$5` - full binary path
        - `$6` - binaries path $(BINARIES_PATH) 
      - `$2` - binary name without path (can be passed with env `INSTALL_BIN_NAME`)
      - `$3` - version argument passed in binary for extract version (can be passed with env `INSTALL_BIN_VERSION_ARG`)
      - `$4` - version to check. Function uses grep for match version (can be passed with env `INSTALL_BIN_VERSION`)

      If binary present and executable and have correct version returns zero code, otherwise - 1, invalid args - 2

  Example:
  ```Makefile
  include *.mk

  DUMMY_BIN = dummy
  DUMMY_FULL_BIN = $(BINARIES_PATH)/$(DUMMY_BIN)

  ifeq ($(OS_CALCULATED), $(OS_LINUX))
  	JQ_PLATFORM = OS_LINUX
  else ifeq ($(OS_CALCULATED), $(OS_MACOS))
		JQ_PLATFORM = macos
  endif
  JQ_PLATFORM_ARCH = $(JQ_PLATFORM)-$(ARCH_CALCULATED)
  bin/jq/check:
		@${INCLUDE_CHECK_BINARY} \
  	if ! check_binary jq "--version" "1.8.1"; then \
			echo "Download..."; \
		fi
  bin/jq:
  	@${INCLUDE_CHECK_BINARY} \
  	url="https://github.com/jqlang/jq/releases/download/jq-@BIN_VER@/jq-$(JQ_PLATFORM_ARCH)"
  	if ! check_and_download_bin jq "--version" "1.8.1" "$$url"; then \
			echo "Download..."; \
		fi
  bin/yq:
		@${INCLUDE_CHECK_BINARY} \
  	url="https://github.com/mikefarah/yq/releases/download/v@BIN_VER@/yq_@BIN_OS@_@BIN_ARCH@"; \
  	if ! check_and_download_bin jq "--version" "4.0.0" "$$url"; then \
			exit 1; \
		fi
  _test/install/dummy: export INSTALL_BIN_NAME = $(DUMMY_BIN)
  _test/install/dummy: export INSTALL_BIN_VERSION_ARG = ver
  _test/install/dummy: export INSTALL_BIN_VERSION = 0.0.1
  _test/install/dummy:
  	@function get_dummy() { \
  		local ver="$$1"; \
  		local arch="$$2"; \
  		local os="$$3"; \
  		local name="$$4"; \
  		local dest="$$5"; \
  		local pt="$$6"; \
  		{ \
  			echo -n "#"; \
  			echo '!/usr/bin/env bash'; \
  			echo 'if [[ $$1 == "ver" ]]; then'; \
  			echo -n '  echo "'; \
  			echo -n "name=$$name; path=$$pt; arch=$$arch; os=$$os; v$$ver"; \
  			echo '"'; \
  			echo 'fi'; \
  		} > "$$dest"; \
  	}; \
  	${INCLUDE_CHECK_BINARY} \
  	if ! check_and_get_bin get_dummy; then \
  		exit 1; \
  	fi; \
  	if [ ! -x "$(DUMMY_FULL_BIN)" ]; then \
  		exit_with_err "$(DUMMY_FULL_BIN) is not executable"; \
  	fi
  ```

- `INCLUDE_BUILD_OUT_NAME` - add next sh function:
  - `build_out_name` - print binary name for build.

      Arguments:
      - `$1` - project name. Required. Also can be passed via env `PROJECT_NAME`.
      - `$2` - platform (os) name. Optional. By default get from `$(OS_CALCULATED)`.
             Also can be passed via env `BUILD_OS`. Should be `linux` or `darwin`.
      - `$3` - arch name. Optional. By default get from `$(ARCH_CALCULATED)`.
             Also can be passed via env `BUILD_ARCH`
             Should be `amd64` or `arm64`.

      Print in format `${project}-${platform}-${arch}`.
      If have errors - returns 1 and output error to stderr
      
      Example:
      ```Makefile
      include *.mk
      export BUILD_PROJECT = test
      build/name/default:
	    @${INCLUDE_BUILD_OUT_NAME} \
      	if ! name="$$(build_out_name)"; then \
	    		exit 1; \
	    	fi; \
      	echo "$$name"
      build/name/mac: export BUILD_OS = $(OS_MACOS)
      build/name/mac: export BUILD_ARCH = $(ARCH_ARM)
      build/name/mac:
	    	@${INCLUDE_BUILD_OUT_NAME} \
      	if ! name="$$(build_out_name)"; then \
	    		exit 1; \
	    	fi; \
      	echo "$$name"
- `INCLUDE_BIN_DYNAMIC` - add next sh function:
   - `check_dynamic_executable` - check that binary is dynamic linked or not.

      Arguments:
      - `$1` - binary path. Required. Also can be passed via env `TARGET_BIN_TO_CHECK`
      - `$2` - if not empty check that executable is dynamic-linked, otherwise that static linked
              Also can be passed via env `TARGET_BIN_SHOULD_DYNAMIC`
              Optional.

      If have argument errors - returns 2, returns 1 if executable not/is dynamic-linked depended on `$2`
      If executable linked correct returns 0.

  Example:
  ```Makefile
  include *.mk

  check/dynamic: export TARGET_BIN_TO_CHECK = $(BUILD_PATH)/app-dynamic
  check/dynamic: export TARGET_BIN_SHOULD_DYNAMIC = true
  check/dynamic:
  	@${INCLUDE_BIN_DYNAMIC} \
  	if ! check_dynamic_executable; then \
  		exit 1; \
  	fi

  check/static: export TARGET_BIN_TO_CHECK = $(BUILD_PATH)/app-static
  check/static:
  	@${INCLUDE_BIN_DYNAMIC} \
  	if ! check_dynamic_executable; then \
  		exit 1; \
  	fi
  ```
- `INCLUDE_DOCKER_UTILS` - add next sh function:
  - `docker_slugify_tag` - prepare string for using as docker tag.

    Arguments:
    - `$1` - string for slugify

  - `docker_build` - build docker image with tag.

    Function output to stdout (or to variable passed via env `RES_TAG_DEST_VAR`) result tag of build with image sha in format:
    ```
    repo/image@sha256:...
    ```

    All docker output will send to stderr.
    
    **WARNING!** If env `DOCKER_IMAGE_BUILD_AND_PUSH` not set, function output local digest.
    
    This digest **can be different** with pushed image in repo.
    
    If you need to save tag to file, please use output 
    that got with `DOCKER_IMAGE_BUILD_AND_PUSH` env set!

    **Also**, every push **can modify result digest** and you will get different digest on each push!

    **For multi-arch images building** pass `DOCKER_IMAGE_BUILD_PLATFORMS` and `DOCKER_IMAGE_BUILD_AND_PUSH=true`.
    If you build on one host, pass make dep target `docker/buildx/install-qemu` for register QEMU binfmt emulators.
    By default, uses `tonistiigi/binfmt` image (can be redeclared with param `BINFMT_IMAGE`).
    If you build on multiple hosts, can pass `DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true`.
    By default, function creates builder instance. If you use your own prepared builder instance, 
    you can pass instance name via `DOCKER_IMAGE_BUILD_BUILDER` param.
    **Warning!** With multi-arch build returned id will non-hashed image id!

    Function returns `255` code with invalid params or internal errors.
    Otherwise returns exit code from last docker operation.
  
    Arguments:
    - `$1` - tag
       
      Can be passed via env `DOCKER_IMAGE_BUILD_TAG`
         
      Required.
    - `$2` - build args dict name.
          
      **WARNING!** If you pass build args dict, pass result tag destination var
      
      via `RES_TAG_DEST_VAR` env and do not use sub-shell like `$(docker_build ...)`
      because dict will not pass to sub-shell!

      Optional.
    - `$3` - labels dict name.
      **WARNING!** If you pass labels dict, pass result tag destination var
      
      via `RES_TAG_DEST_VAR` env and do not use sub-shell like `$()`
      because dict will not pass to sub-shell!
      
      Optional.
    - `$4` - docker file to build
         
      Can be passed via env `DOCKER_IMAGE_BUILD_FILE`
      
      Optional. By default `$(CURDIR)/Dockerfile`
    - `$5` - docker context
      
      Can be passed via env `DOCKER_IMAGE_BUILD_CONTEXT`
      
      Optional. By default `.`

    Also, can be passed next envs: 
    - `DOCKER_IMAGE_BUILD_AND_PUSH=true` - for push after build
    - `RES_TAG_DEST_VAR=var_name` - set result tag to variable instead of print to stdout
    - `DOCKER_IMAGE_BUILD_PLAIN_OUT=true` - for enable plain output for build
    - `DOCKER_IMAGE_BUILD_CACHE_SOURCE="cache_source"` - add cache source
    - `DOCKER_IMAGE_BUILD_PLATFORMS="linux/amd64,linux/arm64"` - build multi-arch image via `docker buildx` (requires `DOCKER_IMAGE_BUILD_AND_PUSH=true`)
    - `DOCKER_IMAGE_BUILD_BUILDER="builder_name"` - `buildx` builder instance name
    - `DOCKER_IMAGE_BUILD_AUTO_BUILDER=true` - automatically create/use `docker-container` `buildx` builder if current driver does not support multi-arch
    - `DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true` - skip local QEMU `binfmt` handler check (e.g. for remote `buildx` nodes)
  - `docker_build_tag_consume` - build docker image with tag consume function.  

    Function output to stdout (or to variable passed via env `RES_TAG_DEST_VAR`) result tag of build with image sha in format:
    ```
    repo/image@sha256:...
    ```

    All docker output will send to stderr.
    
    **WARNING!** If env `DOCKER_IMAGE_BUILD_AND_PUSH` not set, function output local digest.
    
    This digest **can be different** with pushed image in repo.
    
    If you need to save tag to file, please use output 
    that got with `DOCKER_IMAGE_BUILD_AND_PUSH` env set!

    **Also**, every push **can modify result digest** and you will get different digest on each push!

    **For multi-arch images building** pass `DOCKER_IMAGE_BUILD_PLATFORMS` and `DOCKER_IMAGE_BUILD_AND_PUSH=true`.
    If you build on one host, pass make dep target `docker/buildx/install-qemu` for register QEMU binfmt emulators.
    By default, uses `tonistiigi/binfmt` image (can be redeclared with param `BINFMT_IMAGE`).
    If you build on multiple hosts, can pass `DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true`.
    By default, function creates builder instance. If you use your own prepared builder instance, 
    you can pass instance name via `DOCKER_IMAGE_BUILD_BUILDER` param.
    **Warning!** With multi-arch build returned id will non-hashed image id!  

    Function returns `255` code with invalid params or internal errors.
    Otherwise returns exit code from last docker operation.

    Arguments:
    - `$1` - tag consume function name. docker file pass to function as first arg.
      
      Can be passed via env `DOCKER_IMAGE_BUILD_TAG_FUNC`
      
      Required.
    - `$2` - build args dict name.
      
      **WARNING!** If you pass build args dict, pass result tag destination var
      
      via `RES_TAG_DEST_VAR` env and do not use sub-shell like `$(docker_build_tag_consume ...)`
      because dict will not pass to sub-shell!

      Optional.
    - `$3` - labels dict name.
      **WARNING!** If you pass labels dict, pass result tag destination var
      
      via `RES_TAG_DEST_VAR` env and do not use sub-shell like `$()`
      because dict will not pass to sub-shell!
      
      Optional.
    - `$4` - docker file to build.

      Can be passed via env `DOCKER_IMAGE_BUILD_FILE`
      
      Optional. By default `$(CURDIR)/Dockerfile`
    - `$5` - docker context
      
      Can be passed via env DOCKER_IMAGE_BUILD_CONTEXT
      
      Optional. By default `.`
    
    Also, can be passed next envs: 
    - `DOCKER_IMAGE_BUILD_AND_PUSH=true` - for push after build
    - `RES_TAG_DEST_VAR=var_name` - set result tag to variable instead of print to stdout
    - `DOCKER_IMAGE_BUILD_PLAIN_OUT=true` - for enable plain output for build
    - `DOCKER_IMAGE_BUILD_CACHE_SOURCE="cache_source"` - add cache source
    - `DOCKER_IMAGE_BUILD_PLATFORMS="linux/amd64,linux/arm64"` - build multi-arch image via `docker buildx` (requires `DOCKER_IMAGE_BUILD_AND_PUSH=true`)
    - `DOCKER_IMAGE_BUILD_BUILDER="builder_name"` - `buildx` builder instance name
    - `DOCKER_IMAGE_BUILD_AUTO_BUILDER=true` - automatically create/use `docker-container` `buildx` builder if current driver does not support multi-arch
    - `DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true` - skip local QEMU `binfmt` handler check (e.g. for remote `buildx` nodes)
  - `docker_build_and_push` - build and push docker image.

    Function output to stdout (or to variable passed via env `RES_TAG_DEST_VAR`) result tag of build with image sha in format:
    ```
    repo/image@sha256:...
    ```

    All docker output will send to stderr.
    
    **WARNING!** If env `DOCKER_IMAGE_BUILD_AND_PUSH` not set, function output local digest.
    
    This digest **can be different** with pushed image in repo.
    
    If you need to save tag to file, please use output 
    that got with `DOCKER_IMAGE_BUILD_AND_PUSH` env set!

    **Also**, every push **can modify result digest** and you will get different digest on each push!

    **For multi-arch images building** pass `DOCKER_IMAGE_BUILD_PLATFORMS` and `DOCKER_IMAGE_BUILD_AND_PUSH=true`.
    If you build on one host, pass make dep target `docker/buildx/install-qemu` for register QEMU binfmt emulators.
    By default, uses `tonistiigi/binfmt` image (can be redeclared with param `BINFMT_IMAGE`).
    If you build on multiple hosts, can pass `DOCKER_IMAGE_BUILD_SKIP_BINFMT_CHECK=true`.
    By default, function creates builder instance. If you use your own prepared builder instance, 
    you can pass instance name via `DOCKER_IMAGE_BUILD_BUILDER` param.
    **Warning!** With multi-arch build returned id will non-hashed image id! 

    Function returns `255` code with invalid params or internal errors.
    Otherwise returns exit code from last docker operation.

    Arguments:
    - `$1`  - docker build function.

      Should be `docker_build_tag_consume` or `docker_build`.

      Required
    - `$...` - another args passed to docker build function

    Also, you can pass needed envs for passed function.
  - `get_image_labels` - consume docker image labels to dict
    **WARNING!** Do not call inside a subshell `$()` because changes to the destination
    nameref dict will be lost in the parent shell.
    
    Function returns 0 on success, 1 on error.
    
    Arguments:
    - `$1` - docker image name.
      
      Required.
    - `$2` - dest dict variable name.
      
      Required.
  - `get_containers_with_labels_obj` - returns json array with docker containers but Labels is object
    
    Arguments: do not take any arguments
  - `get_containers_by_label` - returns json array (returned from get_containers_with_labels_obj) with docker containers filtered by label

    Arguments:
    - `$1` - label key
    - `$2` - label val

- `INCLUDE_DOCKER_COMPOSE_UTILS` - add next sh function:
  - `get_compose_file` - get docker compose file from env `COMPOSE_FILE` or `$(CURDIR)/docker-compose.yaml`
    
    Arguments: do not take any arguments
  - `check_compose_params` - prepare general args for run docker compose.

    Get docker compose file with `get_compose_file` and check it exist.

    If passed `COMPOSE_ENV` env, check that file is exist and add `--env-file` arg.
    
    If `COMPOSE_ENV` file not exists, print that file is not exist and
    if passed `COMPOSE_ENV_EXAMPLE` env, print usage this example file for create `COMPOSE_ENV` file.

    Arguments:
    - `$1` - array name for set args
  - `run_compose` - run docker compose and returns docker compose exit code.

    Arguments:
    - `$1` - array name for set args, which passed to `check_compose_params`.
    - `...` - another arguments passed to docker compose after general params.
  - `get_docker_compose_containers` - returns json array (returned from get_containers_with_labels_obj) for docker compose file

    Arguments:
    - `$1` - compose file path
  - `has_not_docker_compose_containers` - returns 0 if docker compose file has not containers
    
    Arguments:
    - `$1` - compose file path

  Example:
  ```Makefile
  _test/docker: export DOCKER_IMAGE_BUILD_TAG = nmit212/makefile-common:test
  _test/docker: export DOCKER_IMAGE_BUILD_FILE = $(CURDIR)/docker/Dockerfile
  _test/docker: export DOCKER_IMAGE_BUILD_CONTEXT = $(CURDIR)/docker
  _test/docker:
		@${INCLUDE_DOCKER_UTILS} \
		declare -A my_dict=(); \
		my_dict["FIRST_ARG"]="first"; \
  	my_dict["SECOND_ARG"]="second"; \
		function tag_c() { \
			echo_info "Passed docker file: '$$1'"; \
			echo -n "nmit212/makefile-common:consume-1"; \
		}; \
		id_dest=""; \
  	if ! RES_TAG_DEST_VAR="id_dest" docker_build_tag_consume "tag_c" "my_dict" > /dev/null; then \
  		exit_with_err "Build failed"; \
  	fi; \
  	echo_info "Result id: '$$id_dest'"
  ```

- `INCLUDE_YAML_UTILS` - add next sh functions (`INCLUDE_BASH` and `INCLUDE_STRINGS` also included):

  All functions can be used for both `YAML` and `JSON` content/files because `YAML` is backward-compatible with `JSON`.

  For modification functions (`yaml_set_*`, `yaml_delete_*`) 
  pass `AS_JSON=true` env when working with JSON to keep JSON output format.
  
  Key paths (`key_path`) support both top-level keys and nested paths without a leading dot `.` 
  (for example: `version`, `services.api.image`, `items[0].name`).

  - `yaml_check_valid` - validate yaml or json string content.

    Function returns `0` if content is valid, `1` otherwise.

    Arguments:
    - `$1` - yaml or json content string.

      Required.
    - `$2` - description/name for error logging.

      Optional.

  - `yaml_check_valid_file` - validate yaml or json file.

    Function returns `0` if file exists and contains valid yaml/json, `1` otherwise.

    Arguments:
    - `$1` - path to yaml or json file.

      Required.
    - `$2` - allow empty file flag (`true` to allow empty file).

      Optional. By default empty file treated as invalid.

  - `yaml_extract_key_val` - extract top-level key-value pairs from yaml/json string into bash associative array.

    **WARNING!** Do not call inside sub-shell like `$(yaml_extract_key_val ...)` because destination dict is passed by name (`nameref`) and will not be modified in parent shell!

    Function returns `0` on success, `1` on invalid content or extraction/transform error.

    Arguments:
    - `$1` - yaml or json content string.

      Required.
    - `$2` - destination associative array (`declare -A`) variable name.

      Required.
    - `$3` - value transform function name.

      Called for each extracted pair as: `<func> "<value>" "<key>"`. Should output transformed value to stdout and return `0`.

      Optional. By default value is used as-is.

  - `yaml_extract_key_val_from_file` - extract top-level key-value pairs from yaml/json file into bash associative array.

    **WARNING!** Do not call inside sub-shell like `$(yaml_extract_key_val_from_file ...)` because destination dict is passed by name (`nameref`) and will not be modified in parent shell!

    Function returns `0` on success, `1` on invalid/missing file or extraction/transform error.

    Arguments:
    - `$1` - path to yaml or json file.

      Required.
    - `$2` - destination associative array (`declare -A`) variable name.

      Required.
    - `$3` - value transform function name.

      Called for each extracted pair as: `<func> "<value>" "<key>"`. Should output transformed value to stdout and return `0`.

      Optional. By default value is used as-is.

    Also, can be passed next envs:
    - `CAN_EMPTY_YAML_FILE=true` - allow empty yaml/json file without error (dest dict remains untouched)

  - `yaml_extract_val` - extract scalar value by key path from yaml/json string.

    Function outputs extracted value to stdout.

    Returns `0` on success, `1` on invalid content or extraction error.

    Arguments:
    - `$1` - yaml or json content string.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `version`, `services.api.image`, `items[0].name`).

      Required.

  - `yaml_extract_val_from_file` - extract scalar value by key path from yaml/json file.

    Function outputs extracted value to stdout.

    Returns `0` on success, `1` on invalid/missing file or extraction error.

    Arguments:
    - `$1` - path to yaml or json file.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `version`, `services.api.image`, `items[0].name`).

      Required.
  - `yaml_extract_array` - extract array elements by key path from yaml/json string into bash indexed array.

    **WARNING!** Do not call inside sub-shell like `$(yaml_extract_array ...)` because destination array is passed by name (`nameref`) and will not be modified in parent shell!

    Function returns `0` on success, `1` on invalid content or extraction/transform error.

    Arguments:
    - `$1` - yaml or json content string.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `tags`, `services.web.ports`).

      Required.
    - `$3` - destination indexed array (`declare -a`) variable name.

      Required.
    - `$4` - value transform function name.

      Called for each element as: `<func> "<value>"`. Should output transformed value to stdout and return `0`.

      Optional. By default value is used as-is.

  - `yaml_extract_array_from_file` - extract array elements by key path from yaml/json file into bash indexed array.

    **WARNING!** Do not call inside sub-shell like `$(yaml_extract_array_from_file ...)` because destination array is passed by name (`nameref`) and will not be modified in parent shell!

    Function returns `0` on success, `1` on invalid/missing file or extraction/transform error.

    Arguments:
    - `$1` - path to yaml or json file.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `tags`, `services.web.ports`).

      Required.
    - `$3` - destination indexed array (`declare -a`) variable name.

      Required.
    - `$4` - value transform function name.

      Called for each element as: `<func> "<value>"`. Should output transformed value to stdout and return `0`.

      Optional. By default value is used as-is.

  - `yaml_set_key` - set value by key path in yaml/json string.

    Function outputs updated yaml (or json if `AS_JSON` is set) to stdout.

    Returns `0` on success, otherwise non-zero exit code.

    Arguments:
    - `$1` - yaml or json content string.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `version`, `services.api.replicas`).

      Required.
    - `$3` - value to set (ignored if type is `null`).

      Required.
    - `$4` - value type: `str`, `num`, `bool`, `null`, or `raw` (yq expression).

      Can be passed via env `YAML_SET_TYPE`

      Optional. By default `str`

    Also, can be passed next envs:
    - `AS_JSON=true` - output result in JSON format instead of YAML (required when working with JSON)
    - `YAML_SET_TYPE=type` - value type (`str`, `num`, `bool`, `null`, `raw`)

  - `yaml_set_key_in_file` - set value by key path in yaml/json file in-place.

    Function modifies file in-place and returns `0` on success, otherwise non-zero exit code.

    Arguments:
    - `$1` - path to yaml or json file.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `version`, `services.api.replicas`).

      Required.
    - `$3` - value to set (ignored if type is `null`).

      Required.
    - `$4` - value type: `str`, `num`, `bool`, `null`, or `raw` (yq expression).

      Can be passed via env `YAML_SET_TYPE`

      Optional. By default `str`

    Also, can be passed next envs:
    - `AS_JSON=true` - keep file in JSON format instead of YAML (required when working with JSON files)
    - `YAML_SET_TYPE=type` - value type (`str`, `num`, `bool`, `null`, `raw`)

  - `yaml_delete_key` - delete key by key path from yaml/json string.

    Function outputs updated yaml (or json if `AS_JSON` is set) to stdout.

    Returns `0` on success, otherwise non-zero exit code.

    Arguments:
    - `$1` - yaml or json content string.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `debug`, `services.api.env`).

      Required.

    Also, can be passed next envs:
    - `AS_JSON=true` - output result in JSON format instead of YAML (required when working with JSON)

  - `yaml_delete_key_in_file` - delete key by key path from yaml/json file in-place.

    Function modifies file in-place and returns `0` on success, otherwise non-zero exit code.

    Arguments:
    - `$1` - path to yaml or json file.

      Required.
    - `$2` - key name or nested path without leading dot `.` (e.g. `debug`, `services.api.env`).

      Required.

    Also, can be passed next envs:
    - `AS_JSON=true` - keep file in JSON format instead of YAML (required when working with JSON files)

    Example:
    ```Makefile
    include *.mk
    
    _test/yaml: install/yq:
    	@${INCLUDE_YAML_UTILS} \
	  	${INCLUDE_ECHO} \
	  	yaml_str=$$'version: "1.0.0"\nservices:\n  api:\n    replicas: 2\n    tags:\n      - latest\n      - stable'; \
	  	if ! yaml_check_valid "$$yaml_str" "inline config"; then \
				exit_with_err "Invalid yaml"; \
	  	fi; \
	  	replicas="$$(yaml_extract_val "$$yaml_str" "services.api.replicas")"; \
	  	echo_info "Replicas: $$replicas"; \
	  	declare -a tags=(); \
	  	yaml_extract_array "$$yaml_str" "services.api.tags" "tags"; \
	  	echo_info "Tags: $${tags[*]}"; \
	  	updated_yaml="$$(yaml_set_key "$$yaml_str" "services.api.replicas" "5" "num")"; \
	  	updated_yaml="$$(yaml_set_key "$$updated_yaml" "services.api.enabled" "true" "bool")"; \
	  	updated_yaml="$$(yaml_delete_key "$$updated_yaml" "services.api.tags")"; \
	  	echo_info "Updated YAML:"; \
	  	echo "$$updated_yaml"; \
	  	json_str='{"app": {"name": "demo", "debug": true}}'; \
	  	updated_json="$$(AS_JSON=true yaml_set_key "$$json_str" "app.version" "1.2.0")"; \
	  	updated_json="$$(AS_JSON=true yaml_delete_key "$$updated_json" "app.debug")"; \
	  	echo_info "Updated JSON: $$updated_json"
    ```

## Targets

### Help

- `help` - print help for all marked targets in root Makefile and all includes. Set as default target.
  See instruction for add help and examples [below](#add-targets-to-help-output).

  Params:
  - `t`=*target/name* - if passed output help for passed target `target/name` only
  - `HELP_DISABLE_LIBRARIES`=*true* - if passed output target only from running Makefile.
    If passed ignore another options.
  - `HELP_LIBRARIES_FIRST`=*true* - if passed output targets from running Makefile last, libraries first.
  - `HELP_LIBRARIES_OUT`=*PATHS..* - comma separated full paths libraries for output

    Optional. Can be set with `HELP_LIBRARIES_FIRST`.

### Third-party binaries

- `bin` - create `BINARIES_PATH`
- `install/binary` - check that binary is exists in `BINARIES_PATH` and executable and have correct version, if not - download.
  **WARNING! Call this target with recursive call make to prevent skip run target in another targets multiple times!**

  Params:
  - `INSTALL_BIN_NAME`=*NAME* - name of binary in `BINARIES_PATH`
	- `INSTALL_BIN_VERSION`=*VERSION* - version of binary
	- `INSTALL_BIN_VERSION_ARG`=*ARG* - version argument passed in binary for extract version, by default `--version`
	- `INSTALL_BIN_URL`=*URL* - url for download binary. Can contains: 
	  - `@BIN_VER@`  - replace to version passed via `INSTALL_BIN_VERSION` 
	  - `@BIN_OS@`   - replace to calculated os name `$(OS_CALCULATED)` (linux or darwin)
	  - `@BIN_ARCH@` - replace to calculated os name `$(ARCH_CALCULATED)` (amd64 or arm64)
	  For example: `https://github.com/mikefarah/yq/releases/download/v@BIN_VER@/yq_@BIN_OS@_@BIN_ARCH@`

    Example:
    ```Makefile
    install/yq: export INSTALL_BIN_NAME = $(YQ_BIN_NAME)
    install/yq: export INSTALL_BIN_VERSION = $(YQ_VERSION)
    install/yq: export INSTALL_BIN_URL = https://github.com/mikefarah/yq/releases/download/v@BIN_VER@/yq_@BIN_OS@_@BIN_ARCH@
    install/yq: ## yq https://github.com/mikefarah/yq
    	@$(MAKE) install/binary # USE MAKE FOR PREVENT SKIP TARGET!
    ```
- `check/installed/bin` - check that binary installed in system.
   **WARNING! Call this target with recursive call make to prevent skip run target in another targets multiple times!**

   Params:
   - `BIN_NAME`=*NAME* - name of binary for check

   Example:
   ```Makefile
   check/installed/curl: export BIN_NAME = curl
   check/installed/curl:
	 	@$(MAKE) check/installed/bin # USE MAKE FOR PREVENT SKIP TARGET!
   ```
- `check/installed/tar` - check that GNU `tar` (for MacOS `gtar`) is installed in the system
- `check/installed/find` - check that GNU `find` (for MacOS `gfind`) is installed in the system
- `check/installed/sha256sum` - check that `sha256sum` is installed in the system
- `check/installed/curl` - check that [curl](https://curl.se/) is installed in the system
- `check/installed/docker` - check that [docker](https://www.docker.com/) is installed in the system
- `install/jq` - install [jq](https://github.com/jqlang/jq) to local bin path
- `install/yq` - install [yq](https://github.com/mikefarah/yq) to local bin path
- `clean/common` - remove binaries installed with common package (`yq` and `jq` now)
- `check/bin/linked/dynamic` - check that executable is dynamic-linked

   Params:
   - `TARGET_BIN_TO_CHECK`=*PATH* - path to executable to check

   Example:
    ```Makefile
    check/dynamic: export TARGET_BIN_TO_CHECK = $(BUILD_PATH)/app-dynamic
    check/dynamic: check/bin/linked/dynamic
    ```
- `check/bin/linked/static` - heck that executable is static-linked

   Params:
   - `TARGET_BIN_TO_CHECK`=*PATH* - path to executable to check

   Example:
    ```Makefile
    check/static: export TARGET_BIN_TO_CHECK = $(BUILD_PATH)/app-static
    check/static: check/bin/linked/static
    ```

### Build

Next targets are generic targets for build binaries. Before run creates `BUILD_PATH` dir.
Every target take next params:
- `PROJECT_NAME` - name of project
- `BUILD_TARGET` - make target for run.

Targets pass to `BUILD_TARGET` next params:
- `OUT_BIN`    - output binary file path in `./.build` (can be redeclared with `SET_BUILD_PATH`). 
                 File has next format `$(BUILD_PATH)/$(PROJECT_NAME)-OS-ARCH`
- `BUILD_OS`   - os for build (linux or darwin)
- `BUILD_ARCH` - build arch (amd64 or arm64).

Targets:
- `common/build/dir`       - creates `BUILD_PATH` dir
- `common/build/current`   - build binary for current machine os and arch
- `common/build/linux`     - build binary for current machine arch linux
- `common/build/linux/all` - build binary for linux and all supported arch'es
- `common/build/mac`       - build binary for MacOS and arm64 arch
- `common/build/mac/all`   - build binary for MacOS and all supported arch'es
- `common/build/all`       - build binary for all supported os'es and arch'es
- `clean/build`            - remove `BUILD_PATH` dir.

### Release artifacts

Next target prepare release artifact with calculate sha256 sum.

All next targets uses `RELEASE_PATH` root dir to output artifacts.
By default `$(CURDIR)/.release`, can be redeclared with `SET_RELEASE_PATH` parameter.

Targets:
- `common/release/dir` - create root dir for output artifacts

  Params:
  - `RELEASE_NAME` - name of release (for example, tag). Required.
     Should **not** contains `/` symbol, because this name uses as sub-dir in `RELEASE_PATH`.

- `clean/release` - Delete release directory `RELEASE_PATH`

- `common/release` - prepare release artifacts for upload. See description after describe parameters.
  **WARNING!** Target will not cleanup any files if fail! 

  Params:
  - `PROJECT_NAME`=*NAME* - name of project. Required
  - `RELEASE_NAME`=*NAME* - name of release (for example, tag). Required
     Should not contains `/` symbol, because this name uses as sub-dir in `RELEASE_PATH`.
  - `BINARIES_DIR`=*PATH* - dir with target files or directories. 
	  Optional. By default uses `BUILD_PATH`
  - `ADDITIONAL_ARTIFACTS_DIR`=*PATH* -  if passed all files in this dir
	  will add to release archive for all targets. 
	  Helpful to add install script, systemd service, readme/license files
	  Optional.
	  If passed, but dir not found or not contains any files - fail with error.

  `common/release` target do next operations:
	- create `$(RELEASE_PATH)/$(RELEASE_NAME)` directory.
	
  - find all executable files with `PROJECT_NAME` prefix in `BINARIES_DIR`. 
	  If found one or more executable files:
	  - if `ADDITIONAL_ARTIFACTS_DIR` not empty, for each executable:
        - creates temp directory in `$(RELEASE_PATH)/$(RELEASE_NAME)` with name of executable
        - copy executable (with name `PROJECT_NAME`, **without suffix!**).
        - copy all files from `ADDITIONAL_ARTIFACTS_DIR`
        - chmod to `755` executable
        - creates `{executable name}.tar.gz` archive from temp dir
        - calculate sha256sum from archive and write hash to `{executable name}.tar.gz.sha256sum` file.
        - remove temp dir.
	  - if `ADDITIONAL_ARTIFACTS_DIR` empty:
	    - copy each executable as is (with `PROJECT_NAME` and suffix) to `$(RELEASE_PATH)/$(RELEASE_NAME)`
	    - chmod to `755` executable
	    - calculate sha256sum from executable and write hash to `{executable name}.sha256sum` file.
	  - End of script.
	- If executables not found, find directories with `PROJECT_NAME` prefix in `BINARIES_DIR`.
    This case helpful if you release consists of multiple files, like python project.
	  - If found, for each directory: 
	    - creates temp directory in `$(RELEASE_PATH)/$(RELEASE_NAME)` with name of dir (with `PROJECT_NAME` and suffix)
	    - copy all from directory to temp dir
	    - copy all from `ADDITIONAL_ARTIFACTS_DIR` if it is not empty
	    - creates `{dir name}.tar.gz` archive from temp dir
	    - calculate sha256sum from archive and write hash to `{dir name}.tar.gz.sha256sum` file
	    - remove temp dir.
	 
	- If not found any executable files or directories - fail with error.

  After all you can upload `$(RELEASE_PATH)/$(RELEASE_NAME)` to artifacts of release in `Github` or `Gitlab`.
  
  Output examples: 
  - only binary release without artifacts. 
    
    If you pass:
    - `PROJECT_NAME=app`
    - `RELEASE_NAME=v1.0.0`

    And you `.build/` directory contains next binaries:
    - `app-linux-amd64`
    - `app-linux-arm64`
    
    You will get next files in `.release/v1.0.0`:
    - `app-linux-amd64`
    - `app-linux-amd64.sha256sum`
    - `app-linux-arm64`
    - `app-linux-arm64.sha256sum`
    
  - only binary release with artifacts. 
    
    If you pass:
    - `PROJECT_NAME=app`
    - `RELEASE_NAME=v1.0.0`
    - `ADDITIONAL_ARTIFACTS_DIR=.build/.artifacts`

    You `.build/` directory contains next binaries:
    - `app-linux-amd64`
    - `app-linux-arm64`

    And you `.build/.artifacts` directory contains next files:
    - `README.md`
    - `LICENSE`
    
    You will get next files in `.release/v1.0.0`:
    - `app-linux-amd64.tar.gz`
    - `app-linux-amd64.tar.gz.sha256sum`
    - `app-linux-arm64.tar.gz`
    - `app-linux-arm64.tar.gz.sha256sum`

    `app-linux-amd64.tar.gz` will contains:
    - `/app`
    - `/README.md`
    - `/LICENSE`

### License header check

#### Description

If you need to check that source files contains license header comment
you can use `common/license/check` target.

By default, target grep all files for next strings:

```
${COMMENT_PREFIX} Copyright \d{4}
${COMMENT_PREFIX} license that can be found in the LICENSE file.
```

like (for bash):
```bash
# Copyright 2026
# license that can be found in the LICENSE file.
```

If you need to check your own license header you can pass `FULL_COMMENT_STR`
with license header regexp **(all regexp special symbols should be escaped!)**, like (for c++):

```cpp
/\*\*
\s+My company name
\s+All rights reserved
\*\*/
```

Target split this line and create multiline regexp.

By default, targets check all files in current branch.
If you need to check only changed files between branches (default and current),
pass `ONLY_CHANGED_WITH` param with 'default' branch (git ref).

**Warning! If your project contains multiple sub-projects with different license
or you need to check separate files types (extensions), you need to call target
multiple times. For this you should use recursive `make` call for prevent
cache target run, like:**

```Makefile
include *.mk

check-license/go: export EXTENSION_TO_CHECK = go
check-license/go: export COMMENT_PREFIX = //
check-license/go:
  @$(MAKE) common/license/check

check-license/bash: export EXTENSION_TO_CHECK = sh
check-license/bash: export COMMENT_PREFIX = \#
check-license/bash:
  @$(MAKE) common/license/check

check-license: check-license/go check-license/bash
```

#### Targets

- `common/license/check` - check that all files with extension have license head.
  
  Params:
  - `EXTENSION_TO_CHECK`=*EXT* - extension for find files for check. Required.
	  Should not contains leading `*` and dot `.`.
	  For example: `go`
  - `ONLY_IN_SUB_DIR`=*PATH*   - If passed will find files in passed sub-path 
	  as `$(CURDIR)/ONLY_IN_SUB_DIR`, By default, find in `$(CURDIR)`
  - `COMMENT_PREFIX`=*PREFIX*  - If passed check next strings with this prefix:
    ```
    Copyright YEAR
    license that can be found in the LICENSE file.
    ```
	  If not passed, should pass `FULL_COMMENT_STR`
  - `FULL_COMMENT_STR`=*REGEX*   - If passed check split string by new line
	  and add each line to grep multiline pattern
	  Each line can be regexp with escape special symbols.
	  If not passed should pass COMMENT_PREFIX
  - `SKIP_FILES`=*PATHS*       - comma separated paths without ext for skip checking. Optional
  - `ONLY_CHANGED_WITH`=*REF*  - git ref to check diff. If passed get diff from current and passed ref
	  and check files that changed between current and passed ref.
	  Optional.

  Examples:
  - full comment regexp with only changed files between default (`main`) branch 
    ```Makefile
    define FULL_COMMENT
    /\*\*
    \s+My company name
    \s+All rights reserved
    \*\*/
    endef
    check-license/h: export EXTENSION_TO_CHECK = h
    check-license/h: export ONLY_CHANGED_WITH = main
    check-license/h: export FULL_COMMENT_STR = ${FULL_COMMENT}
    check-license/h:
	    @$(MAKE) common/license/check
    check-license/cpp: export EXTENSION_TO_CHECK = cpp
    check-license/cpp: export ONLY_CHANGED_WITH = main
    check-license/cpp: export FULL_COMMENT_STR = ${FULL_COMMENT}
    check-license/cpp:
	    @$(MAKE) common/license/check
    check-license: check-license/h check-license/cpp
    ```

### Git
- `common/git/check/no-changes` - check that git repo has not changes across all repo.

- `common/git/check/gitignore` - check that gitignore file contains another gitignore files rules.
   Usefully for checking in another includes repos and root makefile that all gitignore rules
   were added to root `.gitignore` file.
   
   Params:
   - `ROOT_GITIGNORE`=*PATH* - path to gitignore file for check (root .gitignore). Default `$(CURDIR)/.gitignore`
   - `GITIGNORES_WITH_REQUIRED_RULES`=*PATHS...* - comma separated paths to gitignore files that should contains `ROOT_GITIGNORE`.

- `common/git/check/has-diff` - check diff in repo and out diffed files.
  
  Params:
  - `TARGET_NAME`=*NAME* - if passed run make target before git diff check. Optional
  - `HAS_DIFF_MSG`=*MSG* - if has diff this message will be printed. Optional. If not passed print files only.
  - `FILES_TO_CHECK`=*REGEXPS...* - comma separated paths regexp for check. Optional
  - `FILES_TO_SKIP`=*REGEXPS...*  - comma separated paths regexp for skip. Optional. Has higher priority.
  - `SKIP_NEW_FILES`=*true* - if `FILES_TO_CHECK` and `FILES_TO_SKIP` not passed
    target will out new files to diff. If passed new files will not.
    If passed, new files will not include to diff.

  Examples:
  ```bash
  make common/git/check/has-diff FILES_TO_SKIP=".*.mk" FILES_TO_CHECK=".*.mk" TARGET_NAME="build/dir"
  make common/git/check/has-diff FILES_TO_SKIP=".*.md,.*.mk" TARGET_NAME="build/dir"
  make common/git/check/has-diff FILES_TO_CHECK=".*.mk"
  make common/git/check/has-diff
  ```
  ```Makefile
  include *.mk
  go/tidy:
  	go mod tidy
  
  check/no-tidy: export FILES_TO_CHECK=go.mod,go.sum
  check/no-tidy: export TARGET_NAME=go/tidy
  check/no-tidy: common/git/check/has-diff
  ```

- `common/git/submodule/upgrade` - upgrade submodule.

  Target cd to `SUBMODULE_DIR` and:
  - Check repo has submodules 
  - Check is `SUBMODULE_DIR` is submodule (check has not empty file `SUBMODULE_DIR/.git`)
  - If passed `CHECKOUT_TO` checkout to this ref.
    If pass `:last:`, then find latest tag in submodule dir after fetch and checkout to its tag.
  - If not passed `CHECKOUT_TO` target checks that submodule has not detach head
    and run `git pull`.
  - In the end update submodules of submodule recursive if not passed (by default) `SKIP_UPGRADE_SUBMODULES`

  Params:
  - `SUBMODULE_DIR`=*PATH* - submodule dir path. Should relative without parents (`..`). Required.
  - `CHECKOUT_TO`=*GIT_REF_OR_TAG* - if passed checkout to passed ref.
	  Otherwise, only pull of current if repo not of tag (detach head).
  - `SKIP_UPGRADE_SUBMODULES`=*true* - if passed do not upgrade recursive submodules in passed submodule.
	  Optional.

- `common/git/submodule/upgrade/latest` - checkout module to latest tag. Runs `common/git/submodule/upgrade` 
   with `CHECKOUT_TO=:last:`.

  Params:
  - `SUBMODULE_DIR`=*PATH* - submodule dir path. Should relative without parents (`..`). Required.
  - `SKIP_UPGRADE_SUBMODULES`=*true* - if passed do not upgrade recursive submodules in passed submodule.
	  Optional.

- `common/git/submodule/remove` - remove submodule.

  Params:
  - `SUBMODULE_DIR`=*PATH* - submodule dir path. Should relative without parents (`..`). Required.

- `makefile-common/upgrade/module` - upgrade makefile-common submodule in your repo

  Params:
  - `CHECKOUT_TO`=*GIT_REF_OR_TAG* - if passed checkout to passed ref, otherwise to latest tag. Optional.

### Github

- `check/installed/gh` - check that GitHub CLI (`gh`) is installed.

- `common/github/upgrade-with-pr` - run target, commit and push changes to branch, and open or comment pull request via `gh`.

  Params:
  - `TARGET_NAME`=*NAME* - make target to run before checking git diff. 
  
    Required.
  - `PR_BRANCH`=*BRANCH* - target git branch name for commit and PR. 
     
    Required.
  - `PR_BASE_BRANCH`=*BRANCH* - base branch to create PR against and merge updates from. 
     
     Optional. By default current branch or `main`.
  - `PR_TITLE`=*TITLE* - pull request title (also used as commit message). 
  
    Required.
  - `PR_BODY`=*BODY* - pull request description body. 
  
    Optional.
  - `PR_ASSIGNEES`=*USERS* - comma-separated GitHub usernames (without `@`) to assign PR and mention in comment. 
  
    Optional.
  - `FILES_TO_CHECK`=*REGEXPS...* - comma-separated paths regexp passed to `common/git/check/has-diff`. 
  
    Optional.
  - `FILES_TO_SKIP`=*REGEXPS...* - comma-separated paths regexp passed to `common/git/check/has-diff`. 
  
    Optional.
  - `SKIP_NEW_FILES`= *true* - passed to `common/git/check/has-diff` to ignore untracked files. 
    
    Optional.

  Example:
  ```Makefile
  upgrade/with-pr: export TARGET_NAME = upgrade/deps
  upgrade/with-pr: export PR_BRANCH = upgrade-deps
  upgrade/with-pr: export PR_TITLE = upgrade dependencies
  upgrade/with-pr: export PR_BODY = Changes:\n- upgrade dependencies
  upgrade/with-pr: export PR_ASSIGNEES = octocat
  upgrade/with-pr: ## Run upgrade target and create/update PR
    @$(MAKE) common/github/upgrade-with-pr
  ```

  Github actions workflow example.

  GitHub Actions setup requirements:
  - **Workflow permissions (`permissions:` block in workflow YAML):**
    - `contents: write` — required to push commits to `PR_BRANCH`.
    - `pull-requests: write` — required to create a new pull request or post a comment via `gh`.
  - **Repository settings in GitHub UI:**
    - Go to **Settings → Actions → General → Workflow permissions**.
    - Select **Read and write permissions** (or keep granular permissions in workflow) 
    
      and enable **Allow GitHub Actions to create and approve pull requests**. 
      
      Without this checkbox, `gh pr create` fails with `403 Forbidden`.
  - **Checkout step requirements:**
    - Set `fetch-depth: 0` so remote branches (`PR_BASE_BRANCH` and `PR_BRANCH`) are available locally.
    - Set `submodules: "recursive"` so `makefile-common` (and any nested submodules) are checked out properly.

  GitHub Actions workflow example (`.github/workflows/upgrade-deps.yaml`):
  ```yaml
  name: Scheduled upgrade

  on:
    schedule:
      - cron: '34 1 * * *'
    workflow_dispatch:

  permissions:
    contents: write
    pull-requests: write

  jobs:
    upgrade:
      runs-on: ubuntu-latest
      steps:
        - name: Checkout repository
          uses: actions/checkout@v7.0.1
          with:
            fetch-depth: 0
            submodules: "recursive"

        - name: Configure git user
          run: |
            git config user.name "github-actions[bot]"
            git config user.email "41898282+github-actions[bot]@https://github.com"

        - name: Run upgrade and create/update PR
          env:
            GH_TOKEN: ${{ github.token }}
            TARGET_NAME: upgrade/deps
            PR_BRANCH: upgrade-deps
            PR_BASE_BRANCH: ${{ github.ref_name }}
            PR_TITLE: upgrade dependencies
            PR_BODY: |
              Changes:
              - upgrade dependencies
            PR_ASSIGNEES: octocat
            FILES_TO_CHECK: .*\.lock
          run: make common/github/upgrade-with-pr
  ```

### Docker and docker compose

Target for docker and docker compose.

For docker compose target can pass `COMPOSE_FILE` params for docker compose file.
If this parameter not passed, use `$(CURDIR)/docker-compose.yaml` file.

**WARNING!** If you pass `COMPOSE_ENV` to `docker/compose/run`, 
`COMPOSE_ENV` **should pass** to `docker/compose/stop` and `docker/compose/logs`!

- `check/installed/docker` - `docker` is installed in the system
- `check/installed/docker/compose` - `docker compose` plugin is installed for docker
- `check/installed/docker/buildx` - `docker buildx` plugin is installed for docker
- `docker/buildx/install-qemu` - register QEMU `binfmt` emulators for multi-arch docker builds.

  Params:
  - `BINFMT_IMAGE` = *IMAGE* - `binfmt` installer image.

    Optional. By default `tonistiigi/binfmt`
  - `BINFMT_ARCHS` = *LIST* - architectures to install.

    Optional. By default `all`
- `docker/compose/run` - down and up docker compose.
  
  Params:
	- `COMPOSE_FILE`=*PATH* - docker compose file. Optional. 
    By default, `$(CURDIR)/docker-compose.yaml`
	- `COMPOSE_REMOVE_VOLUMES`=*true* - if passed, remove volumes. Optional	
	- `COMPOSE_NOT_DETACH`=*true* - if passed, run in not detach mode. Optional
	- `COMPOSE_ENV`=*PATH* - if passed, run compose with `--env-file` arg. Optional
	- `COMPOSE_ENV_EXAMPLE`=*PATH* - if passed, output use this example file for `COMPOSE_ENV`. Optional
	- `COMPOSE_RUN_TARGET`=*TARGET* - if passed, output use `COMPOSE_RUN_TARGET/stop` for stop compose 
	  and `COMPOSE_RUN_TARGET/logs` for output logs in detach mode.
	  Optional

- `docker/compose/stop` -  stop docker compose
  
  Params:
	- `COMPOSE_FILE`=*PATH* - docker compose file. Optional.
    By default, `$(CURDIR)/docker-compose.yaml`
  - `COMPOSE_ENV`=*PATH* - if passed, run compose with `--env-file` arg. 
    If you pass `COMPOSE_ENV` to `docker/compose/run` **should passed**.
  - `COMPOSE_REMOVE_VOLUMES`=*true* - if passed, remove volumes. Optional

`docker/compose/logs` - show logs for docker compose

  Params:
  - `COMPOSE_FILE`=*PATH* - docker compose file. Optional.
    By default, `$(CURDIR)/docker-compose.yaml`
  - `COMPOSE_ENV`=*PATH* - if passed, run compose with `--env-file` arg. 
    If you pass `COMPOSE_ENV` to `docker/compose/run` **should passed**.
  - `FOLLOW`=*true* - if passed, follow logs. Optional
  - `NO_TIMES`=*true* - if passed, no print timestamps.
  - `SERVICE`=*NAME* - if passed, output logs only for passed service `NAME`.
    Also, no output log prefix. Optional
  - `SINCE`=*RELATIVE* - if passed, output last logs from relative timestamp
    Can be `1s` for seconds, `1m` for minutes. Optional
  - `LAST`=*LINES_NUM* - if passed, output last numbers of logs. Optional

### Add targets to help output

#### Example output:

Usage: make ${\color{yellow}target}$ OPTION="${\color{cyan}value}$"

  ${\color{yellow}help}$&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; Show this message
<br>
<br>
**Common. Git**
<br>
<br>
  ${\color{yellow}target}$&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;  Check that gitignore file contains another gitignore files rules.<br>
  &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;
  &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;              ${\color{cyan}PARAM1=val \space First \space param}$<br>
  &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;
  &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;              ${\color{cyan}PARAM2=val \space Second \space param}$

#### Add target to help

After definition target add `## `&nbsp; and description of target after `## `&nbsp; like:

```Makefile
target: ## Target description
	@echo "Hello, world!"
```

If target not marked with `## Description` this target will no output in help!

#### Add options for target

After definition and description add `@##~ ` &nbsp; and parameter description after `##~ `.
For multiple params, add multiple `@##~ ` &nbsp; for every param separated by new line.
Example:

```Makefile
target: ## Target description
	@##~ OP_NAME=name - operation name
	@##~ HELLO_NAME=name - name for output hello
	@echo "Hello, $$HELLO_NAME! Start operation $${OP_NAME}..."
```

#### Group targets

You can add header for group of targets. For it, add `##@ ` &nbsp; comment like:
```Makefile
##@ Build

build/linux: ## Build binary for linux os
	@echo "Build linux..."
build/mac: ## Build binary for linux mac
	@echo "Build mac..."

##@ Cleanup

cleanup/linux: ## Cleanup linux build artifacts
	@rm -rm build/linux
cleanup/mac: ## Cleanup mac build artifacts
	@rm -rm build/mac
cleanup: cleanup/linux cleanup/mac ## Cleanup all build artifacts
```

#### Customize output help in our project

By default, if you use `help` target, target output all libraries target and
all your `Makefile` output in top of output. It is not comfortable.  

Now, you customize output with next variables. For set variables you can write in 
top of you `Makefile`:

```Makefile
HELP_DISABLE_LIBRARIES := true
export HELP_DISABLE_LIBRARIES
....
```

**Warning! Help message for `help` target always output on top of help output!** 

##### Disable output libraries

For disable output libraries targets (output targets only in you `Makefile` and only `Makefile`):

```Makefile
HELP_DISABLE_LIBRARIES := true
export HELP_DISABLE_LIBRARIES
```

**Warning! if you use option `HELP_DISABLE_LIBRARIES`, another options will skip!**

##### Output libraries targets first, your in the end

Also, you can output libraries on top and your targets in the end with `HELP_LIBRARIES_FIRST`:

```Makefile
HELP_LIBRARIES_FIRST := true
export HELP_LIBRARIES_FIRST
```

##### Output not all libraries

Also, you can output some libraries in output. For this set full path directories separated by comma
in variable `HELP_LIBRARIES_OUT`. Another `makefile.inc` repos include `make` variables with 
directory of submodule repo in `include.mk.full.inc` or `include.mk.inc` files in format
`_INC_MK_NAME_ROOT_DIR` like `_INC_MK_GIT_CRYPT_ROOT_DIR` you can use it in this variable like:

```Makefile
HELP_LIBRARIES_OUT := $(_INC_MK_GIT_CRYPT_ROOT_DIR)
export HELP_LIBRARIES_OUT
```

If you separate you `Makefile` for your own includes, you can add `$(CURDIR)` in the list like:

```Makefile
HELP_LIBRARIES_OUT := $(_INC_MK_GIT_CRYPT_ROOT_DIR),$(CURDIR)
export HELP_LIBRARIES_OUT
```

#### Header for you Makefile

For comfortable output, please add [group targets header](#group-targets) to top of you `Makefile`
for logical separating from libraries targets.

For example, If you do not need add your own target header, you `Makefile` contains target
`_test/help/in-end` and run 

```bash
make HELP_DISABLE_LIBRARIES=true
```

you will get next mixed output:

```
Usage: make <target> OPTION=<value>

Common. Makefile help
  help                                        Show this message
                                                t=target/name               - if passed output help for passed target only
                                                HELP_DISABLE_LIBRARIES=true - if passed output target only from running Makefile
                                                                            - If passed ignore another options.
                                                HELP_LIBRARIES_FIRST=true   - if passed output targets from running Makefile last,
                                                                            - libraries first
                                                HELP_LIBRARIES_OUT=PATHS..  - Comma separated full paths libraries for output
                                                                            - Optional. Can be set with HELP_LIBRARIES_FIRST
  _test/help/in-end                           Help in end test
                                                PRINT_PARAM=STR - Print string           
                                                                  Optional. Default: NOT_SET
```

And, for example, if you add header `My super project` like:

```Makefile
include $(CURDIR)/makefile-go/include.mk.inc

HELP_DISABLE_LIBRARIES := true
export HELP_DISABLE_LIBRARIES

export PROJECT_NAME=docker-proxy
export GO_TARGET=./cmd

TEST_TMP_DIR = $(CURDIR)/.tmp

define BUILD_VARIABLES_TEST_ENABLE_SKIP_PERM
github.com/name212/docker-proxy/pkg/utils/permissions.AllowSkipEnv=true
endef

##@ My super project

_test/help/in-end:
	@mkdir -p "$(TEST_TMP_DIR)"
```

and run:

```bash
make HELP_DISABLE_LIBRARIES=true
```

you will get next comfortable output:

```
Usage: make <target> OPTION=<value>

Common. Makefile help
  help                                        Show this message
                                                t=target/name               - if passed output help for passed target only
                                                HELP_DISABLE_LIBRARIES=true - if passed output target only from running Makefile
                                                                            - If passed ignore another options.
                                                HELP_LIBRARIES_FIRST=true   - if passed output targets from running Makefile last,
                                                                            - libraries first
                                                HELP_LIBRARIES_OUT=PATHS..  - Comma separated full paths libraries for output
                                                                            - Optional. Can be set with HELP_LIBRARIES_FIRST

My super project
  _test/help/in-end                           Help in end test
                                                PRINT_PARAM=STR - Print string           
                                                                  Optional. Default: NOT_SET
```
