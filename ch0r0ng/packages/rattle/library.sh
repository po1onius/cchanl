set -euo pipefail
source bootstrap/steps.sh

lib=$1
threads=$2
mkdir -p "$lib"
for crate in $(crates library/std); do
    key=$(name "$crate")
    src=$(root "$crate")
    printf '从源码构建标准库 %s，使用 %s 个线程\n' "$key" "$threads"
    options=(--crate-name "$key" --library-crates "$key" --threads "$threads")
    interfaces=()
    for dep in $(dependencies "$crate"); do
        base=$lib/$(name "$dep")
        interfaces+=(--interface "$base.rti" --codegen-interface "$base.rtc")
    done
    bodies=()
    for dep in $(crates "$crate"); do
        if [[ "$dep" != "$crate" ]]; then
            bodies+=("$lib/$(name "$dep").rtb")
        fi
    done
    rattle interface "${options[@]}" "${interfaces[@]}" --output "$lib/$key.rti" \
        --codegen-output "$lib/$key.rtc" "$src"
    rattle bodies "${options[@]}" "${interfaces[@]}" --output "$lib/$key.rtb" \
        --export-output "$lib/$key.rtg" "$src"
    rattle object "${options[@]}" -O3 --output "$lib/$key.rto" \
        "$lib/$key.rtb" "${bodies[@]}"
    ln -s "$key.rto" "$lib/$key.rts"
done
