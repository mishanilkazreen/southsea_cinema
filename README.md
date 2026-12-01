# Southsea Cinema

A Flutter app for browsing the films showing at Southsea Cinema, adding
tickets to a basket and saving completed bookings. The app is set up for
Android only.

It is a mobile version of the
[Southsea Cinema website](https://southseacinema.savoysystems.co.uk/SouthseaCinema.dll/),
built for the Programming Applications and Programming Languages (M30235)
and User Experience Design and Implementation (M32605) coursework at the
University of Portsmouth.

## Features

- Browse the films and their screening times from the bundled film list.
- Open a film to read its description and choose up to 5 adult tickets.
- Review the basket, remove tickets and see the service charge and total due.
- Buy the tickets to save a numbered booking. If saving fails, the basket is
  kept.
- See past bookings below the basket, newest first. Bookings are stored
  locally in SQLite; the basket is held in memory.
- Each booking saves its films as separate items, so past bookings list
  every film with its quantity, ticket price and line total.
- Save profile details and preferences on the device, including a dark mode
  setting that switches the app between dark and light themes.

## Platform

The app runs on Android only, because it saves bookings in a SQLite database
file on the device. Use an Android emulator or a physical Android device.
Running it in a browser or on a desktop shows a message asking you to use
Android instead.

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) with the Android
  toolchain set up.
- An Android emulator or device.
- Git.

### Clone

```bash
git clone https://github.com/mishanilkazreen/southsea_cinema.git
cd southsea_cinema
```

### Install dependencies

```bash
flutter pub get
```

### Run

Start an Android emulator or connect a device, then run:

```bash
flutter run
```

The first time the app opens, it creates its database with three sample
bookings (1001 to 1003), so your first booking is number 1004.

## Tests

Run the automated unit and widget tests with:

```bash
flutter test
```

These tests use an in-memory SQLite database and in-memory preferences, so
they do not need an Android emulator. Running the app itself does need an
Android emulator or device.

To measure test coverage, run `flutter test --coverage`. The report is
written to `coverage/lcov.info`.

## Project structure

- `lib/models/` holds the data classes, such as `Movie`, `BasketItem` and
  `Booking`.
- `lib/repositories/` holds the film list and the in-memory basket.
- `lib/database/` holds the SQLite database for saved bookings.
- `lib/screens/` holds the home, film listing, basket and settings screens.
- `lib/widgets/` holds the reusable button, the film card and the navigation
  drawer.
- `assets/data/movies.json` holds the films and their screening times.
- `test/` mirrors the folders in `lib/`.

## Screenshots

### Home

The home page lists the films that are showing, with a button to book each
one.

![A screenshot of the Southsea Cinema home page](images/home_screenshot.png)

### Basket and past bookings

The basket shows the chosen tickets, the service charge and the total due,
with past bookings listed below.

![A screenshot of the basket with tickets and past bookings](images/basket_screenshot.png)

### Dark and light mode

The settings page saves the profile details and preferences. Turning off
dark mode and saving switches the app from the dark theme to a light theme.

![A screenshot of the settings page in dark mode](images/dark_mode_screenshot.png)

![A screenshot of the settings page in light mode](images/light_mode_screenshot.png)
