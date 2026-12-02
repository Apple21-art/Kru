#!/usr/bin/env bash
# Kru R56: concise, aliased library folders compile through the ONE native
# HIR -> SSA -> Machine IR -> ELF pipeline. No manifest, host compiler, eval,
# C ABI, dynamic linking, network access or package-manager dependency.
#
#   libs/physics/mod.kru          use physics;          physics::energy(...)
#   libs/physics/motion.kru       use physics::motion;  physics::motion::speed(...)
#   libs/physics/motion/mod.kru   use physics::motion;  (folder alternative)
#
# In folder libraries, `fn energy(...)` is exported as `physics::energy(...)`;
# `self::helper(...)` resolves to the current source-module namespace.
# Built-in `use math::int;` and legacy kru::/community:: imports stay supported.
kru_resolve_source() (
  set -euo pipefail
  export LC_ALL=C
  local input=$1 output=$2 project_root root_module namespace rel candidate key token line prefix
  local -A done=() active=()
  local total_bytes=0 nmodules=0 modules163_verified=0 modules163_fatal=0 modules165_verified=0
  [[ -f "$input" && ! -L "$input" ]] || { echo 'Kru: missing or symlink source' >&2; exit 3; }
  project_root=$(cd -- "$(dirname -- "$input")" && pwd -P)
  # Conventional src/main.kru layout: libs/ and stdlib/ live beside src/.
  if [[ ${project_root##*/} == src && -d ${project_root%/*}/libs ]]; then
    project_root=${project_root%/*}
  fi
  # Preserve bytes and R40 scanner performance when there are no imports.
  if ! LC_ALL=C grep -qE '^[[:space:]]*use[[:space:]]' -- "$input"; then
    cp -- "$input" "$output"
    return 0
  fi
  _module_path() {
    local name=$1 rest part base kind resolved suffix
    MODULE_NS=''; MODULE_KIND=''; MODULE_FILE=''
    if [[ $name == kru::* ]]; then
      rest=${name#kru::};base="$root/stdlib";kind=legacy
    elif [[ $name == community::* ]]; then
      rest=${name#community::};base="$project_root/modules";kind=legacy
    elif [[ $name == std::* ]]; then
      rest=${name#std::};base="$root/stdlib";kind=standard
    elif [[ $name == math || $name == math::* ]]; then
      rest=$name;base="$root/stdlib";kind=standard
    else
      rest=$name;base="$project_root/libs";kind=library
    fi
    [[ $rest =~ ^[a-zA-Z_][a-zA-Z0-9_]*(::[a-zA-Z_][a-zA-Z0-9_]*)*$ ]] || { echo "Kru: malformed library path: $name" >&2;return 2; }
    [[ -d $base && ! -L $base ]] || { echo "Kru: missing or unsafe library root: $base" >&2;return 3; }
    # Split by :: and disallow every intermediate symlink, including folders.
    local IFS=':'
    local -a pieces=()
    read -r -a pieces <<< "${rest//::/:}"
    candidate=$base
    for part in "${pieces[@]}"; do
      candidate+=/$part
      [[ ! -L $candidate ]] || { echo "Kru: library symlink not allowed: $candidate" >&2;return 3; }
    done
    resolved=''
    if [[ -f ${candidate}.kru && ! -L ${candidate}.kru ]]; then
      resolved=${candidate}.kru
    elif [[ -d $candidate && ! -L $candidate && -f $candidate/mod.kru && ! -L $candidate/mod.kru ]]; then
      resolved=$candidate/mod.kru
    elif [[ -d $candidate && ! -L $candidate && -f $candidate/lib.kru && ! -L $candidate/lib.kru ]]; then
      resolved=$candidate/lib.kru
    elif [[ -d $candidate && ! -L $candidate ]]; then
      # A package can consist entirely of individual `.kru` files.
      # Importing the folder includes immediate children in bytewise filename
      # order. Nested folders are imported explicitly or by their own root.
      resolved=$candidate
      kind=directory
    fi
    [[ -n $resolved ]] || { echo "Kru: library not found: $name (expected .kru or folder/mod.kru)" >&2;return 3; }
    # Never accept an ambiguous file-versus-folder module definition.
    if [[ -f ${candidate}.kru && ( -f $candidate/mod.kru || -f $candidate/lib.kru ) ]]; then
      echo "Kru: ambiguous library paths for $name" >&2; return 3
    fi
    MODULE_NS=$rest
    MODULE_KIND=$kind
    MODULE_FILE=$resolved
  }
  _resolve_file() {
    local name=$1 file=$2 key=$3 kind=$4 ns=$5 imported line declaration ident rest alias target
    # Every source file has its own alias table. Imports in one package cannot
    # silently rename identifiers in another package (Bash dynamic scoping
    # would otherwise leak parent aliases into nested imports).
    local -A imported_aliases=() direct_aliases=()
    local codepart commentpart old_alias replacement pending matched rewritten
    local -a alias_names=()
    [[ -z ${active[$key]:-} ]] || { echo "Kru: circular import: $name" >&2;return 2; }
    [[ -z ${done[$key]:-} ]] || return 0
    (( nmodules < 256 )) || { echo 'Kru: current compiler supports at most 256 resolved source modules' >&2;return 2; }
    active[$key]=1
    (( nmodules+=1 ))
    if [[ $kind == directory ]]; then
      # Bash glob expansion is ordered under the invariant LC_ALL=C setting.
      # Direct file modules gain their filename as the namespace component.
      local -a children=()
      local child stem
      local previous_nullglob
      shopt -s nullglob
      children=("$file"/*.kru)
      shopt -u nullglob
      (( ${#children[@]} > 0 )) || { echo "Kru: library folder has no .kru sources: $name" >&2;return 2; }
      for child in "${children[@]}"; do
        [[ -f $child && ! -L $child ]] || { echo "Kru: unsafe library file: $child" >&2;return 2; }
        stem=${child##*/};stem=${stem%.kru}
        [[ $stem =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || { echo "Kru: invalid library filename: $stem" >&2;return 2; }
        _resolve_file "$name::$stem" "$child" "$child" library "$ns::$stem" || return $?
      done
      unset 'active[$key]'
      done[$key]=1
      return 0
    fi
    # R163 only bypasses the line loop for large, unchanged imported modules.
    # The bounded builtin read avoids helper startup/hash on tiny imports. Root
    # files retain the complete existing lowering path. Eligibility is decided
    # by the native helper over the entire file before it emits any bytes.
    if [[ $kind != root ]]; then
      local modules163_prefix='' modules163_status modules163_actual
      local modules163_helper="$root/compiler/prebuilt/kru-modules163.elf"
      IFS= read -r -n1536 -d '' modules163_prefix < "$file" || :
      if (( ${#modules163_prefix} >= 1536 )) &&
         [[ -e $modules163_helper || -L $modules163_helper ]]; then
        if (( modules163_verified == 0 )); then
          [[ -f $modules163_helper && ! -L $modules163_helper && -x $modules163_helper ]] || {
            echo 'Kru: unsafe pinned module helper' >&2; modules163_fatal=1; return 3;
          }
          local modules163_digest=''
          [[ -f $root/compiler/modules163/pins.sh && ! -L $root/compiler/modules163/pins.sh ]] || {
            echo 'Kru: missing module helper pin' >&2; modules163_fatal=1; return 3;
          }
          source "$root/compiler/modules163/pins.sh"
          modules163_actual=$(sha256sum -- "$modules163_helper") || { modules163_fatal=1; return 3; }
          [[ ${modules163_actual%% *} == "$modules163_digest" && $modules163_digest =~ ^[0-9a-f]{64}$ ]] || {
            echo 'Kru: pinned module helper SHA-256 mismatch' >&2; modules163_fatal=1; return 3;
          }
          modules163_verified=1
        fi
        if "$modules163_helper" "$file" "$kind" "$ns"; then
          unset 'active[$key]'
          done[$key]=1
          return 0
        else
          modules163_status=$?
          (( modules163_status == 2 )) || {
            echo 'Kru: native module helper I/O failure' >&2; modules163_fatal=1; return 3;
          }
        fi
      fi
    fi
    # R165 lowers only a validated trailing region. Imports and their exact
    # order remain resolver-owned; unsupported tails return no bytes.
    local modules165_prefix='' modules165_large=0 modules165_tried=0 modules165_line=0
    IFS= read -r -n1536 -d '' modules165_prefix < "$file" || :
    (( ${#modules165_prefix} < 1536 )) || modules165_large=1
    while IFS= read -r line || [[ -n $line ]]; do
      modules165_line=$((modules165_line+1))
      if [[ $line == *use* && $line =~ ^[[:space:]]*use[[:space:]]+([a-zA-Z_][a-zA-Z0-9_:]*)([[:space:]]+as[[:space:]]+([a-zA-Z_][a-zA-Z0-9_]*))?\;[[:space:]]*(//.*)?$ ]]; then
        modules165_tried=0
        imported=${BASH_REMATCH[1]}
        alias=${BASH_REMATCH[3]:-}
        # A local alias can also shorten a subsequent nested import:
        # `use physics as p; use p::motion as m;`
        for old_alias in "${alias_names[@]}"; do
          if [[ $imported == "$old_alias"::* ]]; then
            imported=${imported/#"$old_alias"::/${imported_aliases[$old_alias]}::}
            break
          fi
        done
        _module_path "$imported" || return $?
        local module_file=$MODULE_FILE module_kind=$MODULE_KIND module_ns=$MODULE_NS
        if [[ -n $alias ]]; then
          case "$alias" in
            fn|pub|ret|let|var|mut|ref|const|if|else|while|for|match|use|self|as|main|true|false)
              echo "Kru: reserved import alias: $alias" >&2;return 2;;
          esac
          [[ -z ${imported_aliases[$alias]+present} ]] || {
            echo "Kru: duplicate import alias '$alias' in $name" >&2;return 2;
          }
          imported_aliases[$alias]=$module_ns
          alias_names+=("$alias")
          # A one-function module can also be called directly by its alias,
          # e.g. `use math::int::max as top; top(1,2)`. Module-style calls
          # (`use physics as p; p.energy(...)`) work for all imports.
          if [[ -f $module_file ]]; then
            local declared='' found=0 decl_name decl_line
            while IFS= read -r decl_line || [[ -n $decl_line ]]; do
              if [[ $decl_line == *fn* && $decl_line =~ ^[[:space:]]*(pub[[:space:]]+)?fn[[:space:]]+([a-zA-Z_][a-zA-Z0-9_:]*)[[:space:]]*\( ]]; then
                decl_name=${BASH_REMATCH[2]}
                (( found+=1 ))
                if [[ $decl_name == *::* ]];then
                  declared=$decl_name
                else
                  declared=$module_ns::$decl_name
                fi
              fi
            done < "$module_file"
            if (( found == 1 ));then direct_aliases[$alias]=$declared;fi
          fi
        fi
        _resolve_file "$imported" "$module_file" "$module_file" "$module_kind" "$module_ns" || return $?
      elif [[ $line == *use* && $line =~ ^[[:space:]]*use[[:space:]] ]]; then
        echo "Kru: unsupported import in $name (expected: use name; or use name as short;)" >&2;return 2
      else
        if (( modules165_large && modules165_tried == 0 )); then
          modules165_tried=1
          local modules165_helper="$root/compiler/prebuilt/kru-modules165.elf"
          if [[ -e $modules165_helper || -L $modules165_helper ]]; then
            if (( modules165_verified == 0 )); then
              [[ -f $modules165_helper && ! -L $modules165_helper && -x $modules165_helper &&
                 -f $root/compiler/modules165/pins.sh && ! -L $root/compiler/modules165/pins.sh ]] || {
                echo 'Kru: unsafe pinned module tail helper' >&2; modules163_fatal=1; return 3;
              }
              local modules165_digest='' modules165_actual
              source "$root/compiler/modules165/pins.sh"
              modules165_actual=$(sha256sum -- "$modules165_helper") || { modules163_fatal=1; return 3; }
              [[ ${modules165_actual%% *} == "$modules165_digest" && $modules165_digest =~ ^[0-9a-f]{64}$ ]] || {
                echo 'Kru: pinned module tail helper SHA-256 mismatch' >&2; modules163_fatal=1; return 3;
              }
              modules165_verified=1
            fi
            local -a modules165_aliases=()
            for old_alias in "${alias_names[@]}"; do
              modules165_aliases+=("$old_alias" "${imported_aliases[$old_alias]}" "${direct_aliases[$old_alias]:-}")
            done
            local modules165_status
            if "$modules165_helper" "$file" "$kind" "$ns" "$((modules165_line-1))" "${modules165_aliases[@]}"; then
              unset 'active[$key]'
              done[$key]=1
              return 0
            else
              modules165_status=$?
              (( modules165_status == 2 )) || {
                echo 'Kru: native module tail helper I/O failure' >&2; modules163_fatal=1; return 3;
              }
            fi
          fi
        fi
        # This is a source-level library lowering step, not a second compiler.
        # Only package modules opt in. The native parser owns the function body.
        # Optional dot-call spelling: `physics.energy(...)` and
        # `physics.motion.speed(...)` become native qualified calls. Only
        # Only complete dotted paths followed by a call are namespace sugar.
        # Ordinary struct fields (v.x) are owned by the native source parser.
        # Use qualified punctuation only in the code, never in trailing //
        # comments. The native i32 frontend does not yet accept string tokens.
        codepart=${line%%//*};commentpart=''
        if [[ $line == *//* ]]; then commentpart=${line#"$codepart"}; fi
        if (( ${#alias_names[@]} > 0 )) && [[ $codepart == *fn* && $codepart =~ ^[[:space:]]*(pub[[:space:]]+)?fn[[:space:]]+([a-zA-Z_][a-zA-Z0-9_]*)[[:space:]]*\( ]]; then
          ident=${BASH_REMATCH[2]}
          if [[ -n ${imported_aliases[$ident]+present} ]]; then
            echo "Kru: function '$ident' conflicts with import alias in $name" >&2
            return 2
          fi
        fi
        if [[ $codepart == *.* ]]; then
          local dotted_call='([a-zA-Z_][a-zA-Z0-9_]*(\.[a-zA-Z_][a-zA-Z0-9_]*)+)[[:space:]]*\('
          local dotted_path dotted_replacement
          while [[ $codepart =~ $dotted_call ]]; do
            matched=${BASH_REMATCH[0]}
            dotted_path=${BASH_REMATCH[1]}
            dotted_replacement=${dotted_path//./::}${matched#"$dotted_path"}
            codepart=${codepart/"$matched"/"$dotted_replacement"}
          done
        fi
        for old_alias in "${alias_names[@]}"; do
          [[ $codepart == *"$old_alias"* ]] || continue
          target=${imported_aliases[$old_alias]}
          # Build the rewritten line left-to-right without rescanning output.
          # This avoids self-replacement loops for aliases such as
          # `use physics::motion as physics;` (whose expansion starts with
          # "physics" again). Replacements require a whole root identifier.
          pending=$codepart;rewritten=''
          while [[ $pending =~ (^|[^a-zA-Z0-9_:])${old_alias}:: ]]; do
            matched=${BASH_REMATCH[0]}
            replacement=${BASH_REMATCH[1]}${target}::
            rewritten+=${pending%%"$matched"*}$replacement
            pending=${pending#*"$matched"}
          done
          codepart=$rewritten$pending
          if [[ -n ${direct_aliases[$old_alias]+present} ]]; then
            target=${direct_aliases[$old_alias]}
            pending=$codepart;rewritten=''
            while [[ $pending =~ (^|[^a-zA-Z0-9_:])${old_alias}[[:space:]]*\( ]]; do
              matched=${BASH_REMATCH[0]}
              replacement=${BASH_REMATCH[1]}${target}'('
              rewritten+=${pending%%"$matched"*}$replacement
              pending=${pending#*"$matched"}
            done
            codepart=$rewritten$pending
          fi
        done
        line=$codepart$commentpart
        if [[ $kind == library ]]; then
          if [[ $line == *fn* && $line =~ ^([[:space:]]*(pub[[:space:]]+)?fn[[:space:]]+)([a-zA-Z_][a-zA-Z0-9_:]*)(.*)$ ]]; then
            prefix=${BASH_REMATCH[1]};ident=${BASH_REMATCH[3]};rest=${BASH_REMATCH[4]}
            if [[ $ident != *::* ]]; then
              line="${prefix}${ns}::${ident}${rest}"
            elif [[ $ident != "$ns"::* && $ident != "$ns" ]]; then
              # A one-function leaf module may deliberately export the exact
              # module name. Folder imports visit the same leaf through the
              # directory path, so preserve that established public symbol.
              # Other namespaces remain forbidden (no re-export spoofing).
              echo "Kru: a function in $name cannot declare another library's namespace: $ident" >&2;return 2
            fi
          fi
          # An explicit self:: reference means a function in this same module.
          line=${line//self::/${ns}::}
        fi
        printf '%s\n' "$line"
      fi
    done < "$file"
    unset 'active[$key]'
    done[$key]=1
  }
  # Resolve depth-first, stable on disk and independent of environment search paths.
  _resolve_file '<root>' "$input" "$input" root '' > "$output" || { rm -f -- "$output"; (( modules163_fatal == 0 )) || return 3; return 2; }
  total_bytes=$(wc -c < "$output")
  (( total_bytes <= 16777216 )) || { echo 'Kru: resolved source exceeds 16 MiB' >&2;rm -f -- "$output";return 2; }
)
