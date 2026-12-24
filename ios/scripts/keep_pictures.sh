#!/bin/bash
# Keeps a picture of every main screen, exactly as the running app shows it.
# usage: keep_pictures.sh <simulator id> <app> <destination folder>
set -u
PHONE=$1 APP=$2 FOLDER=$3
mkdir -p "$FOLDER"

xcrun simctl bootstatus "$PHONE" > /dev/null
xcrun simctl status_bar "$PHONE" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
# Pictures are of screens at rest.
xcrun simctl spawn "$PHONE" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
echo "Reduce Motion: $(xcrun simctl spawn "$PHONE" defaults read com.apple.Accessibility ReduceMotionEnabled)"
xcrun simctl install "$PHONE" "$APP"

picture() {
  local name=$1 before="" now="" start=$SECONDS
  shift
  xcrun simctl launch --terminate-running-process "$PHONE" com.calapres.app "$@" > /dev/null
  sleep 10
  # A screen that looks the same twice in a row has finished loading.
  for _ in 1 2 3 4 5 6; do
    xcrun simctl io "$PHONE" screenshot "$FOLDER/$name.png" > /dev/null 2>&1
    now=$(md5 -q "$FOLDER/$name.png")
    [ "$now" = "$before" ] && break
    before=$now
    sleep 4
  done
  echo "$name after $((SECONDS - start)) s"
}

picture 01-start -open start
picture 02-start-colours -open start -scroll 900
picture 03-start-end -open start -scroll 5000
picture 04-start-offline -open start/offline
picture 05-burner -open burner
picture 06-burner-words -open burner/words
picture 07-burner-gray -open burner/gray
picture 08-burner-card -open burner/card
picture 09-burner-review -open burner/review
picture 10-perfumes -open perfumes
picture 11-perfumes-all -open perfumes/all
# With the first, this one shows every perfume, so an empty place in the list is seen.
picture 12-perfumes-end -open perfumes/all -scroll 5000
picture 13-perfumes-none -open perfumes/none
picture 14-perfumes-loading -open perfumes/loading
picture 15-perfumes-first-offline -open perfumes/first-offline
picture 16-perfumes-store-down -open perfumes/store-down
picture 17-perfumes-saved -open perfumes/saved
picture 18-cart-empty -open cart
picture 19-cart-full -open cart/full
picture 20-cart-undo -open cart/undo
picture 21-cart-sold-out -open cart/sold-out
picture 22-cart-failed -open cart/failed
picture 23-order-engraved -open order/engraved
picture 24-order-perfume -open order/perfume
picture 25-more -open more
picture 26-more-end -open more -scroll 5000
picture 27-favorites-empty -open more/favorites
picture 28-favorites -open more/saved
picture 29-search -open search
# The same screens for somebody who needs very large text.
xcrun simctl ui "$PHONE" content_size accessibility-large
picture 30-large-start -open start
picture 31-large-burner -open burner/words
picture 32-large-perfumes -open perfumes/all
picture 33-large-cart -open cart/full
xcrun simctl ui "$PHONE" content_size large
xcrun simctl terminate "$PHONE" com.calapres.app > /dev/null 2>&1 || true
