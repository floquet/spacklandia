pRepo="$HOME/repos-$(hostname)/github/spacklandia"
pPetsc="$pRepo/experiments/petsc-intel"

mkdir -p "$pPetsc"
cp -v "$HOME/Downloads/README.md" "$pPetsc/"
cp -v /tmp/petsc-intel-spec.txt /tmp/petsc-intel-*-spec.txt "$pPetsc/"
git -C "$pRepo" status --short
