"""Kitty kitten helper that jumps to the previous or next search marker."""

from kittens.tui.handler import result_handler
from kitty.boss import Boss


def main(args: list[str]) -> None:
    """No-op UI entry point; navigation happens in `handle_result`."""


@result_handler(no_ui=True)
def handle_result(
    args: list[str], answer: str, target_window_id: int, boss: Boss
) -> None:
    """Scroll the target kitty window to the next or previous marker."""
    window = boss.window_id_map.get(target_window_id)
    if window is not None:
        go_next = len(args) > 1 and args[1] != "prev"
        window.scroll_to_mark(prev=not go_next)
