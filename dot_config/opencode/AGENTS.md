# Global OpenCode Rules

Use edit over write.
Test after changes.

`grep` is GNU grep; `rg` is ripgrep. Their flags are not interchangeable:
`rg -E` means `--encoding`, not extended regex. Alternation is bare in rg
(`rg 'foo|bar'`), include/exclude is `-g '*.go'`, PCRE is `-P`. Prefer the
built-in `grep`/`glob` tools over shelling out to either.

