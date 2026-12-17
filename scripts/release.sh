#!/bin/bash
set -euo pipefail
cd dist
for file in *-SHA256SUMS; do sha256sum -c "$file"; done
cat *-SHA256SUMS > SHA256SUMS
tag="OpenWrt_$(date +%Y%m%d)_$GITHUB_RUN_ID"
{
  echo 'N1 单臂旁路由，首次请在隔离网络访问 192.168.10.20 并设置 root 密码。'
  echo '请先备份配置。Honk 和 HomeProxy 只启用一个。'
  for info in *.build-info.txt; do
    echo
    echo '~~~'
    cat "$info"
    echo '~~~'
  done
} > ../notes.md
for manifest in *.manifest; do
  previous=$(gh release list --limit 100 --exclude-drafts --exclude-pre-releases --json tagName --jq '.[].tagName | select(test("^OpenWrt_[0-9]{8}_[0-9]+$"))' | sed -n '1p')
  if [[ -n $previous ]] && gh release download "$previous" --pattern "$manifest" -D ../previous; then
    diff -u "../previous/$manifest" "$manifest" > "$manifest.diff" || test $? = 1
    if [[ ! -s $manifest.diff ]]; then echo 'No package changes' > "$manifest.diff"; fi
  fi
done
gh release create "$tag" ./* --target "$GITHUB_SHA" --title "$tag" --notes-file ../notes.md
gh release list --limit 100 --exclude-drafts --exclude-pre-releases --json tagName --jq '.[].tagName | select(test("^OpenWrt_[0-9]{8}_[0-9]+$"))' |
  tail -n +6 | while read -r old; do gh release delete "$old" --yes --cleanup-tag; done
