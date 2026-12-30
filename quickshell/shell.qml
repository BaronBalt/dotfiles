//@ pragma UseQApplication
import Quickshell

// Quickshell port of ~/.config/waybar. One bar per monitor.
ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Launcher {}
    Switcher {}
    Overview {}
}
