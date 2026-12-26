#!/usr/bin/env python3
"""
Notification inline-reply dispatcher.

Called by Quickshell's Notifications service when a user submits an inline reply
from the Dynamic Island. Performs two actions:
  1. If Beeper Desktop is running locally (via ~/.config/BeeperTexts/account.db),
     matches the notification against recent chats and posts the reply directly
     through Beeper's local HTTP API (port 23373).
  2. Emits the freedesktop `NotificationReplied` D-Bus signal so standard
     desktop applications listening for inline replies receive it too.
"""

import argparse
import json
import os
import re
import sqlite3
import sys
import urllib.parse
import urllib.request

BEEPER_DB_PATH = os.path.expanduser("~/.config/BeeperTexts/account.db")
BEEPER_API_BASE = "http://127.0.0.1:23373/v1"


def is_word_match(needle: str, haystack: str) -> bool:
    """Return True if `needle` appears as a whole word inside `haystack`."""
    if not needle or not haystack:
        return False
    if len(needle) < 2:
        return needle.lower() == haystack.lower()
    pattern = r"\b" + re.escape(needle.lower()) + r"\b"
    return bool(re.search(pattern, haystack.lower()))


def _load_beeper_token() -> str | None:
    """Read the Beeper local API access token from BeeperTexts' SQLite database."""
    if not os.path.exists(BEEPER_DB_PATH):
        return None
    conn = sqlite3.connect(BEEPER_DB_PATH)
    try:
        row = conn.execute("SELECT access_token FROM account").fetchone()
        return row[0] if row else None
    finally:
        conn.close()


def _score_chat_match(chat: dict, summary_clean: str, body_clean: str) -> int:
    """Score how closely a Beeper chat matches the notification's summary and body."""
    title = (chat.get("title") or "").strip().lower()
    preview = chat.get("preview", {})
    sender = (preview.get("senderName") or "").strip().lower()
    last_text = (preview.get("text") or "").strip().lower()

    score = 0

    # Match notification summary against chat title, preview sender, and participants
    if summary_clean:
        if summary_clean == title:
            score += 50
        elif is_word_match(summary_clean, title) or is_word_match(title, summary_clean):
            score += 30

        if summary_clean == sender:
            score += 45
        elif is_word_match(summary_clean, sender) or is_word_match(sender, summary_clean):
            score += 25

        for participant in chat.get("participants", {}).get("items", []):
            full_name = (participant.get("fullName") or "").strip().lower()
            if not full_name:
                continue
            if summary_clean == full_name:
                score += 40
                break
            if is_word_match(summary_clean, full_name) or is_word_match(full_name, summary_clean):
                score += 20
                break

    # Match notification body against the latest message preview text
    if body_clean and last_text:
        if body_clean == last_text:
            score += 30
        elif len(body_clean) >= 4 and (body_clean in last_text or last_text in body_clean):
            score += 15

    return score


def _find_target_chat(chats: list[dict], app_name: str, summary: str, body: str) -> dict | None:
    """Pick the best-matching Beeper chat for a notification, if any."""
    summary_clean = summary.strip().lower()
    body_clean = body.strip().lower()
    app_lower = app_name.strip().lower()
    is_beeper = any(name in app_lower for name in ("beeper", "texts"))

    matches: list[tuple[int, dict]] = []
    for chat in chats:
        score = _score_chat_match(chat, summary_clean, body_clean)
        if score > 0:
            matches.append((score, chat))

    if matches:
        # Break score ties by most recent chat activity
        matches.sort(key=lambda item: (item[0], item[1].get("lastActivity") or ""), reverse=True)
        best_score, best_chat = matches[0]
        if best_score >= 20 or is_beeper:
            return best_chat
        return None

    # If the notification clearly came from Beeper but text didn't match, fall back to latest chat
    if is_beeper and chats:
        return max(chats, key=lambda item: item.get("lastActivity") or "")

    return None


def send_beeper_reply(app_name: str, summary: str, body: str, reply_text: str) -> bool:
    """Attempt to send the reply directly through Beeper's local HTTP API."""
    try:
        token = _load_beeper_token()
        if not token:
            return False

        # Fetch active chats from local Beeper Desktop API
        chats_req = urllib.request.Request(
            f"{BEEPER_API_BASE}/chats",
            headers={"Authorization": f"Bearer {token}"},
        )
        with urllib.request.urlopen(chats_req, timeout=3) as resp:
            data = json.loads(resp.read().decode("utf-8"))

        target_chat = _find_target_chat(data.get("items", []), app_name, summary, body)
        if not target_chat:
            print(f"[send_reply] No matching Beeper chat found for summary='{summary}' (app='{app_name}')")
            return False

        chat_id = target_chat["id"]
        chat_title = target_chat.get("title")
        print(f"[send_reply] Target Beeper chat: '{chat_title}' ({chat_id})")

        post_url = f"{BEEPER_API_BASE}/chats/{urllib.parse.quote(chat_id)}/messages"
        payload = json.dumps({"text": reply_text}).encode("utf-8")
        post_req = urllib.request.Request(
            post_url,
            data=payload,
            headers={
                "Authorization": f"Bearer {token}",
                "Content-Type": "application/json",
            },
            method="POST",
        )
        with urllib.request.urlopen(post_req, timeout=5) as post_resp:
            res_data = json.loads(post_resp.read().decode("utf-8"))
            print(f"[send_reply] Sent successfully to Beeper! Pending message ID: {res_data.get('pendingMessageID')}")
            return True
    except Exception as exc:
        print(f"[send_reply] Beeper error: {exc}", file=sys.stderr)
        return False


def emit_dbus_reply(notif_id: int, reply_text: str) -> None:
    """Emit the standard `NotificationReplied` signal on the D-Bus session bus."""
    try:
        import dbus
        import dbus.lowlevel

        bus = dbus.SessionBus()
        msg = dbus.lowlevel.SignalMessage(
            "/org/freedesktop/Notifications",
            "org.freedesktop.Notifications",
            "NotificationReplied",
        )
        msg.append(dbus.UInt32(notif_id), signature="u")
        msg.append(dbus.String(reply_text), signature="s")
        bus.send_message(msg)
        print(f"[send_reply] Emitted D-Bus NotificationReplied({notif_id}, '{reply_text}')")
    except Exception as exc:
        print(f"[send_reply] D-Bus emit error: {exc}", file=sys.stderr)


def main() -> int:
    parser = argparse.ArgumentParser(description="Dispatch notification inline replies to Beeper and D-Bus.")
    parser.add_argument("--id", type=int, default=0, help="Freedesktop notification ID")
    parser.add_argument("--app", default="", help="Source application name")
    parser.add_argument("--summary", default="", help="Notification summary/title")
    parser.add_argument("--body", default="", help="Notification body text")
    parser.add_argument("--text", default="", help="Reply message text")
    args = parser.parse_args()

    print(f"[send_reply] Request: id={args.id}, app='{args.app}', summary='{args.summary}', text='{args.text}'")

    send_beeper_reply(args.app, args.summary, args.body, args.text)
    emit_dbus_reply(args.id, args.text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
