lsblk() {
  if (( $# == 0 )) && [[ -t 1 ]]; then
    command lsblk -e7 -o NAME,FSTYPE,SIZE,FSAVAIL,FSUSE%,MOUNTPOINTS
  else
    command lsblk "$@"
  fi
}
