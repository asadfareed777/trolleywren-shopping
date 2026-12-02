<p align="center">
  <img src="docs/banner.png" alt="Trolleywren: shopping app in Flutter" width="100%"/>
</p>

<h1 align="center">Trolleywren: Shopping App in Flutter</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3-02569B?logo=flutter&logoColor=white"/>
  <img src="https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white"/>
  <img src="https://img.shields.io/badge/State-Riverpod-6C47FF"/>
  <img src="https://img.shields.io/badge/Routing-go__router-15121F"/>
  <img src="https://img.shields.io/badge/Tests-50-16A34A"/>
</p>

<p align="center">
  <a href="https://github.com/asadfareed777/trolleywren-shopping/releases/latest">
    <img src="https://img.shields.io/badge/Download-APK-6C47FF?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"/>
  </a>
  &nbsp;
  <a href="https://github.com/asadfareed777/trolleywren-shopping/actions/workflows/flutter.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/asadfareed777/trolleywren-shopping/flutter.yml?branch=main&style=for-the-badge&label=CI" alt="CI status"/>
  </a>
</p>

Trolleywren is a storefront app built with Flutter and Riverpod. Shoppers can browse and search a catalogue, filter and sort it, pick colours and sizes, save favourites, and build a bag that is kept between launches. Promo codes and free-shipping rules apply in the bag, and orders go through a validated three-step checkout. Every price in the UI comes from one pure-Dart pricing engine that is covered by unit tests.

## Demo

<p align="center"><img src="docs/demo.gif" alt="Trolleywren demo" width="320"/></p>

## Screens

| Shop | Product | Bag | Checkout | Orders |
|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/screens/shop.png" width="160"/> | <img src="docs/screens/product.png" width="160"/> | <img src="docs/screens/bag.png" width="160"/> | <img src="docs/screens/checkout.png" width="160"/> | <img src="docs/screens/orders.png" width="160"/> |

## Features

- **Catalogue:** search across several words (name, brand and category), category chips, a filter sheet that shows a live result count (max price, rating, on sale), five sort orders, a Trending row and pull to refresh.
- **Product page:** colour swatches, size chips that know which variants are sold out, quantity with a per-order limit, highlights and a rating histogram.
- **Bag:** merges repeat variants, swipe to remove, a free-shipping progress bar, and promo codes (`WELCOME10`, `SAVE15`, `SHIPFREE`) with clear messages when a code doesn't apply. A saved code stops discounting if the bag drops below its minimum.
- **Persistence:** the bag and saved items survive app restarts via `shared_preferences`. Corrupt saved data falls back to an empty bag instead of crashing.
- **Checkout:** address, then delivery speed (with real delivery dates), then payment. Card checks include brand detection, the Luhn checksum, expiry through the end of the month and a CVC length that depends on the brand. A live card preview and input formatters are included.
- **Orders:** confirmation screen, order history and a status timeline.

## Architecture

```
lib/
├── core/                    # pure Dart, no Flutter imports
│   ├── money.dart           # integer cents, formatting, dates
│   └── domain/              # Product, CatalogQuery, Cart, PricingPolicy, Address/CardForm/PaymentValidator, Order
├── data/
│   ├── catalog_data.dart    # generated from tool/trolleywren_catalog.py
│   ├── catalog_repository.dart  # interface + fake with latency (swap for HTTP)
│   └── local_store.dart     # key-value store: SharedPreferences / in-memory
├── state/                   # Riverpod Notifiers & providers
│   ├── providers.dart       # infrastructure, catalogue, query, tabs
│   ├── cart_state.dart      # bag, delivery, price summary, wishlist
│   └── checkout_state.dart  # 3-step checkout + orders
└── ui/                      # screens & widgets (Material 3)
```

- **One source of truth for money:** `PricingPolicy.summarize()` turns a `Cart` into a `PriceSummary` (subtotal, discount, shipping, tax, total). The bag, checkout, confirmation and order history all read that summary.
- **Infrastructure is injected:** the clock, the store, the catalogue repository and the payment delay are providers. Tests override them, so the suite is deterministic and fast.
- **Immutable state:** `Cart` and `CheckoutState` are immutable value objects. Notifiers only replace state, so widgets rebuild precisely through `select`.

## Run it

```bash
flutter create --platforms=android,ios --org com.asadfareed --project-name trolleywren .   # generates platform folders once
flutter pub get
flutter test
flutter run
```

## Tests

`flutter test` runs **50 tests**:

- **domain_test:** money formatting and rounding, the sale maths, variant availability, catalogue consistency, search, filters and sorting, cart merging, limits, removal and save/restore, and the pricing engine (free shipping, express, tax, every promo, invalid and expired promos, a discount never exceeding the subtotal, delivery windows).
- **checkout_test:** card brands, Luhn, number, expiry and CVC messages, address validation and the input formatters.
- **state_test:** the Riverpod providers end to end. This covers query to visible products, trending, the cart notifier with promos, persistence across a simulated restart, the wishlist, address errors blocking the flow, a bad card being rejected, and a successful order (correct total, order saved, bag emptied, express delivery).
- **widget_test:** shop to product to add to bag (badge updates), search narrowing the grid, and a saved bag restored with its promo and total.

CI runs analyze, the tests and a release APK build on every push.

## Roadmap

- REST/GraphQL `CatalogRepository` with paging and image caching
- A real payment-provider SDK behind `CheckoutNotifier`
- Accounts with order sync, plus push notifications for order status
- Dark theme and localisation

## License

MIT. See [LICENSE](LICENSE). All brands, products and people in the demo are fictional.

---

<p align="center">Built by <a href="https://github.com/asadfareed777"><b>Asad Fareed</b></a>, Senior Android & Flutter Engineer</p>
