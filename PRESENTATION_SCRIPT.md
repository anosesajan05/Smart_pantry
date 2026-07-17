# Five-minute classroom presentation script

## Opening (30 seconds)

“Good morning. Our project is Smart Pantry, a cross-platform Flutter application that helps households track stored products, manage expiry dates and reduce food waste. The same codebase runs on the web, Windows and Android.”

## Problem and solution (45 seconds)

“People often forget what is inside the fridge, freezer or cupboard. This causes duplicate purchases and expired food. Smart Pantry solves this by giving a visual overview, warning the user about expiry risk and suggesting which products should be used first.”

## Technical design (45 seconds)

“The user interface is built with Flutter Material 3. Each product is represented by a PantryItem model. Data is converted to JSON and saved locally with SharedPreferences, so the app continues to work without an account or internet connection. The layout changes automatically between mobile bottom navigation and desktop side navigation.”

## Live demo (2 minutes)

1. Show dashboard totals and pantry-health score.
2. Add a product and select category, quantity, location and expiry date.
3. Open Inventory, search and filter the list.
4. Edit an item and use one unit.
5. Show the colour-coded fresh, expiring and expired states.
6. Open Smart Tips and explain the recommendations.
7. Resize the window and show responsive behaviour.

## Deployment (30 seconds)

“We demonstrate the project as a web application and a native Windows application. We can also run it on an Android phone in debug mode. The source code and documentation are available in the GitHub repository shown on the first slide.”

## Conclusion (30 seconds)

“Smart Pantry is useful, easy to operate and designed for realistic extension. Future improvements include barcode scanning, notifications, cloud synchronisation and advanced recipe recommendations.”
