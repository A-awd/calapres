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

picture 01-home -open home
picture 02-home-more -open home -scroll 620
picture 03-home-end -open home -scroll 5000
picture 04-home-offline -open home/offline
picture 05-shop -open shop
picture 06-shop-end -open shop -scroll 5000
picture 07-shop-burners -open shop/burners
picture 08-shop-hair -open shop/hair
picture 09-shop-filtered -open shop/filtered
picture 10-shop-none -open shop/none
picture 11-shop-loading -open shop/loading
picture 12-shop-first-offline -open shop/first-offline
picture 13-shop-store-down -open shop/store-down
picture 14-perfume -open perfume/sizes
picture 15-perfume-scene -open perfume/scene -scroll 420
picture 16-perfume-end -open perfume/sizes -scroll 5000
picture 17-burner -open burner
picture 18-burner-words -open burner/words
picture 19-burner-end -open burner/words -scroll 5000
picture 20-burner-phrase -open burner/phrase
picture 21-burner-none -open burner/none
picture 22-burner-gray -open burner/gray
picture 23-burner-letters -open burner/letters
picture 24-burner-card -open burner/card
picture 25-cart-empty -open cart
picture 26-cart-full -open cart/full
picture 27-cart-end -open cart/full -scroll 5000
picture 28-cart-sold-out -open cart/sold-out
picture 29-cart-failed -open cart/failed
picture 30-order-engraved -open order/engraved
picture 31-order-perfume -open order/perfume
picture 32-more -open more
picture 33-more-end -open more -scroll 5000
picture 34-favorites-empty -open favorites
picture 35-favorites -open favorites/saved
picture 36-search -open search
picture 37-home-scent -open home -scroll 1480
picture 38-home-burners -open home -scroll 2080
picture 39-burner-form -open burner/words -scroll 560
# The same screens for somebody who needs very large text.
xcrun simctl ui "$PHONE" content_size accessibility-large
picture 40-large-home -open home
picture 41-large-shop -open shop
picture 42-large-burner -open burner/words
picture 43-large-perfume -open perfume/sizes
picture 44-large-cart -open cart/full
xcrun simctl ui "$PHONE" content_size large
xcrun simctl terminate "$PHONE" com.calapres.app > /dev/null 2>&1 || true
