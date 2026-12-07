# Cute Pink Hangman Game — Assembly Language

A 16-bit x86 real-mode assembly project developed as a group coursework project for Computer Organization and Assembly Language (COAL).

## Project Details

- **Project:** Cute Pink Hangman Game Start Screen
- **Assembler:** NASM
- **Format:** DOS .COM program
- **Execution environment:** DOS / DOSBox
- **Source format:** `[org 0x100]`

## Source Files

| File | Description |
|---|---|
| `Cute-Pink-Hangman-Game.asm` | Main NASM assembly source |
| `Cute-Pink-Hangman-Game-Text-Copy.txt` | Text-format copy of the assembly source |

## Concepts Demonstrated

The source comments identify the use of subroutines, stack frames, text-mode video memory at B800h, string instructions such as STOSW/LODSB, and software interrupts.

## Build and Run

Use NASM to assemble the .COM program, then run it in a DOS-compatible environment such as DOSBox. For example:

```bash
nasm -f bin Cute-Pink-Hangman-Game.asm -o hangman.com
```

Then open DOSBox, mount the output directory and run `hangman.com`.

## Team

Fajar, Hafsa, Ayesha, Maha and Zainab.

## Academic Note

This is a student group project. The text copy is retained alongside the main assembly source for reference.
