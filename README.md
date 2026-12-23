# assembly

A collection of my personal assembly projects. I'm using this repo to learn and keep my work in one place.

## Projects

| Project | Description |
|---------|-------------|
| [`blackjack`](blackjack/) | A console blackjack game for Windows, written in NASM (x64). Hit or stand against the dealer. |
| [`guessGame`](guessGame/) | A console guessing game game for Windows, written in NASM (x64). The computer generates a number and you have 4 tries to guess it. |
| [`sorter`](sorter/) | A console list sorter for Windows, written in NASM (x64). Prints a predefined list, then sorts it and prints the sorted list. (WIP) |

## Building

Projects are written for [NASM](https://www.nasm.us/) and tested on Windows 11. For example, to build `blackjack`:

```
nasm -f win64 blackjack/blackjackV1.asm -o blackjackV1.obj
link /subsystem:console /entry:start blackjackV1.obj kernel32.lib
```

A prebuilt `blackjackV1.exe` is also included in the project folder. Other Windows versions may show formatting or escape-character issues (see `blackjack/programInfo`).

## Feedback welcome

I'm still learning, so **any criticism or suggestions for improvement are welcome and appreciated**. If you spot a bug, a cleaner approach, or something I could do better, please open an issue or pull request, or just tell me.

## License

[MIT](LICENSE)
