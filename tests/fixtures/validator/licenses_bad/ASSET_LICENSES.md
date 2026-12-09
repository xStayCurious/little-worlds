# Asset Licenses

## Registry

| path | license | author | source | notes |
|---|---|---|---|---|
| assets/core/good.png | CC0-1.0 | A | https://example.invalid/a | ok |
| assets/core/proprietary.png | All-Rights-Reserved | A | https://example.invalid/a | bad license |
| assets/core/noauthor.png | CC-BY-4.0 |  | https://example.invalid/a | empty author |
| assets/core/dup.png | CC0-1.0 | A | s | first |
| assets/core/dup.png | CC0-1.0 | A | s | second |
| assets/core/gone.png | CC0-1.0 | A | s | no such file |
| assets/core/*.png | CC0-1.0 | A | s | glob |
| /abs/assets/x.png | CC0-1.0 | A | s | absolute |
| assets/../traversal.txt | CC0-1.0 | A | s | traversal |
| assets/core/short.png | CC0-1.0 | A |
