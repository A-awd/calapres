#!/bin/bash
# Keeps a picture of every main screen, exactly as the running app shows it.
# usage: keep_pictures.sh <simulator id> <app> <destination folder>
set -u
PHONE=$1 APP=$2 FOLDER=$3
mkdir -p "$FOLDER"

xcrun simctl bootstatus "$PHONE" > /dev/null
xcrun simctl status_bar "$PHONE" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
# The film and the moving smoke are drawn by the processor here and leave no time for anything else.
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
picture 02-home-burners -open home -scroll 540
picture 03-home-perfumes -open home -scroll 1200
picture 04-home-families -open home -scroll 2300
picture 05-burner -open burner/beige
picture 06-burner-engraving -open burner/beige -scroll 620
picture 07-perfumes -open perfumes
# Together these three show every perfume, so an empty place in the list is seen.
picture 07-perfumes-middle -open perfumes -scroll 700
picture 07-perfumes-end -open perfumes -scroll 1500
picture 08-perfume -open product/chanel-coromandel
picture 09-perfume-notes -open product/chanel-coromandel -scroll 500
picture 10-shop -open shop
picture 11-favorites -open favorites
picture 12-cart-empty -open cart
picture 13-more -open more
picture 14-search -open search

# The home page as it moves: first the film, then the smoke rising from the three burners.
film() {
  local name=$1
  shift
  xcrun simctl launch --terminate-running-process "$PHONE" com.calapres.app "$@" > /dev/null
  sleep 15
  perl -e 'alarm shift; exec @ARGV' 60 xcrun simctl io "$PHONE" recordVideo --codec h264 --force "$FOLDER/$name.mp4" > /dev/null 2>&1 &
  local recorder=$!
  sleep 8
  kill -INT "$recorder"
  wait "$recorder"
  echo "$name $(du -h "$FOLDER/$name.mp4" | cut -f1)"
}
set -m # A recording only ends well when it can be interrupted.
xcrun simctl spawn "$PHONE" defaults write com.apple.Accessibility ReduceMotionEnabled -bool false
film 15-home-moving -open home
film 16-smoke-moving -open home -scroll 540
xcrun simctl spawn "$PHONE" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
xcrun simctl terminate "$PHONE" com.calapres.app > /dev/null 2>&1 || true
