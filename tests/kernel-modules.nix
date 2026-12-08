# A reduced configuration drops modules silently when a dependency goes.
{
  pkgs,
  kernel,
  boards,
}:
pkgs.runCommand "m1n1x-kernel-modules" { nativeBuildInputs = [ pkgs.dtc ]; } ''
  dir=${kernel.modules}/lib/modules/${kernel.modDirVersion}
  { find "$dir" -name '*.ko*'; cat "$dir/modules.builtin"; } \
    | sed -E 's|.*/||; s|\.ko.*||; s|-|_|g' | sort -u > available
  missing=0
  while read -r name; do
    case "$name" in "" | "#"*) continue ;; esac
    if ! grep -qx "''${name//-/_}" available; then
      echo "missing: $name"
      missing=1
    fi
  done < ${../pkgs/linux/required-modules.txt}
  [ "$missing" = 0 ] || exit 1

  ${pkgs.lib.concatStringsSep "\n" (
    pkgs.lib.mapAttrsToList (board: profile: ''
      test "$(fdtget -t s ${kernel}/dtbs/apple/${profile.soc}-${board}.dtb / compatible | cut -d' ' -f1)" = apple,${board}
    '') boards
  )}

  for board in j773g j713; do
    dtb=${kernel}/dtbs/apple/t8132-$board.dtb
    for node in /sound /soc/aop@390c00000 /soc/aop@390c00000/audio; do
      fdtget -p "$dtb" "$node" > /dev/null
      case "$(fdtget -t s -d okay "$dtb" "$node" status)" in
        okay | ok) ;;
        *) echo "$board: audio node $node is disabled" >&2; exit 1 ;;
      esac
    done
  done
  echo ok > $out
''
