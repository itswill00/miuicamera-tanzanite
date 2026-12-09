#!/usr/bin/env bash
# Clear the auto-night (ASD b3) bits in a tanzanite device_features XML.
# b0:flash b1:hdr b2:motion b3:night
set -euo pipefail
xml="${1:?usage: $0 <path/to/tanzanite.xml>}"
sed -i 's|<integer name="camera_supported_asd">11</integer>|<integer name="camera_supported_asd">3</integer>|' "$xml"
sed -i 's|<integer name="camera_supported_front_asd">10</integer>|<integer name="camera_supported_front_asd">2</integer>|' "$xml"
grep -E 'camera_supported_asd|camera_supported_front_asd' "$xml"
