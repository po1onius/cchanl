set -euo pipefail

prefix=$1
example=$prefix/share/doc/rattle/bank
compiler=$prefix/bin/rattle
library=core,os,access,heap,global,alloc,std
inputs=()
for crate in ${library//,/ }; do
    inputs+=("$crate=$prefix/lib/rattle/$crate.rti")
done

"$compiler" --help > usage
grep -q '^usage: rattle ' usage
for mode in '' --baseline -O3; do
    printf '用已安装的编译器和标准库测试 bank 示例，编译模式为 %s\n' "${mode:-dev}"
    "$compiler" build --unproved --threads "$2" --crate-name bank --output bank \
        --library-crates "$library" ${mode:+"$mode"} "${inputs[@]}" \
        "bank=$example/src/main.rt,core,std"
    ./bank > actual.txt
    diff -u "$example/expected.txt" actual.txt
done
