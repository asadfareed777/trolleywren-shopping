"""Single source of truth for the Trolleywren demo catalogue.

`python3 trolleywren_catalog.py <repo>` writes lib/data/catalog_data.dart; the mockup
scripts import the same data so screenshots match the app exactly.
All brands and products are fictional.
"""
import sys, pathlib

CATEGORIES = [  # (enum name, label, emoji, tint top, tint bottom)
    ("audio", "Audio", "🎧", "#EDE9FF", "#D9D0FF"),
    ("wearables", "Wearables", "⌚", "#E0F2FE", "#BAE6FD"),
    ("shoes", "Shoes", "👟", "#ECFCCB", "#D9F99D"),
    ("bags", "Bags", "🎒", "#FFEDD5", "#FED7AA"),
    ("home", "Home", "🛋️", "#DCFCE7", "#BBF7D0"),
    ("kitchen", "Kitchen", "☕", "#FEF3C7", "#FDE68A"),
    ("accessories", "Accessories", "🕶️", "#FCE7F3", "#FBCFE8"),
]

# id, name, brand, category, emoji, price, compareAt, rating, reviews, newness, tag, maxPerOrder,
# colors [(name, hex)], sizes, unavailable variant keys, description, highlights
P = [
    ("a1", "Wireless ANC Headphones", "Trolleywren Sound", "audio", "🎧", 18900, 22900, 4.8, 1284, 9, "Bestseller", 3,
     [("Midnight", "#1F2937"), ("Sand", "#D6C7A9"), ("Sage", "#9CAF88")], [], [],
     "Over-ear headphones with adaptive noise cancelling, plush memory-foam cushions and a 40-hour battery that tops up 5 hours of play in 10 minutes.",
     ["Adaptive noise cancelling", "40 h battery, USB-C fast charge", "Multipoint Bluetooth 5.3"]),
    ("f1", "Everyday Running Shoe", "Trolleywren Active", "shoes", "👟", 12900, 15900, 4.7, 2031, 8, "Bestseller", 2,
     [("Lime", "#A3E635"), ("Cloud", "#E2E8F0"), ("Ink", "#111827")], ["40", "41", "42", "43", "44"], ["Lime/44", "Ink/40"],
     "A light daily trainer with a springy foam midsole and a breathable knit upper that hugs without pinching.",
     ["Responsive foam midsole", "Recycled knit upper", "8 mm heel drop"]),
    ("b1", "Commuter Backpack 22L", "Trolleywren Travel", "bags", "🎒", 8900, None, 4.8, 1105, 6, None, 3,
     [("Charcoal", "#334155"), ("Forest", "#166534"), ("Rust", "#9A3412")], [], [],
     "Water-resistant everyday pack with a padded 16\" laptop sleeve, quick-grab top pocket and a luggage pass-through.",
     ["Fits 16\" laptops", "Water-resistant recycled shell", "Lifetime repairs"]),
    ("w1", "GPS Smartwatch", "Trolleywren Tech", "wearables", "⌚", 24900, None, 4.7, 918, 10, "New", 2,
     [("Graphite", "#374151"), ("Silver", "#CBD5E1")], ["41 mm", "45 mm"], ["Silver/45 mm"],
     "An always-on smartwatch that tracks heart rate, sleep and 60+ workouts, with GPS built in and a 7-day battery.",
     ["Always-on AMOLED display", "Built-in GPS", "7-day battery"]),
    ("k1", "Pour-Over Coffee Kit", "Trolleywren Kitchen", "kitchen", "☕", 4900, 5900, 4.8, 847, 5, None, 4,
     [("Clear", "#E0F2FE"), ("Smoke", "#57534E")], [], [],
     "Borosilicate dripper, carafe and reusable steel filter: everything you need for a bright, clean cup.",
     ["Heat-proof borosilicate glass", "Reusable steel filter", "Makes 1–4 cups"]),
    ("h1", "Ceramic Planter Set", "Trolleywren Home", "home", "🌿", 3900, None, 4.9, 702, 11, "New", 4,
     [("Terracotta", "#C2410C"), ("Chalk", "#F5F5F4")], [], [],
     "Three hand-thrown planters with drainage holes and matching saucers, in small, medium and large.",
     ["Set of 3 sizes", "Drainage holes + saucers", "Hand-thrown stoneware"]),
    ("a2", "Mini Bluetooth Speaker", "Trolleywren Sound", "audio", "🔊", 5900, None, 4.6, 642, 12, "New", 4,
     [("Coral", "#F87171"), ("Slate", "#475569"), ("Ice", "#BAE6FD")], [], [],
     "Pocket-sized speaker with surprisingly full sound, IP67 dust and water resistance and 12 hours of play.",
     ["IP67 waterproof", "12 h playtime", "Pair two for stereo"]),
    ("x1", "Polarised Sunglasses", "Trolleywren Style", "accessories", "🕶️", 7900, 9900, 4.4, 214, 4, None, 3,
     [("Tortoise", "#78350F"), ("Black", "#111827")], [], [],
     "Polarised lenses in a lightweight acetate frame with spring hinges and a recycled-leather case.",
     ["Polarised UV400 lenses", "Spring hinges", "Case included"]),
    ("b2", "Weekender Duffel", "Trolleywren Travel", "bags", "👜", 11900, 13900, 4.6, 318, 3, None, 2,
     [("Camel", "#C08A4A"), ("Black", "#111827")], [], [],
     "A 40-litre carry-on duffel with a separate shoe compartment and padded shoulder strap.",
     ["40 L, carry-on size", "Shoe compartment", "Detachable strap"]),
    ("h2", "LED Desk Lamp", "Trolleywren Home", "home", "💡", 6900, None, 4.5, 389, 7, None, 3,
     [("Matte White", "#F8FAFC"), ("Brass", "#CA8A04")], [], [],
     "Dimmable LED desk lamp with warm-to-cool colour control and a weighted base that doesn't wobble.",
     ["Warm–cool colour control", "Touch dimmer", "USB-C port in base"]),
    ("k2", "Ceramic Mug Duo", "Trolleywren Kitchen", "kitchen", "🍵", 2800, None, 4.6, 533, 2, None, 6,
     [("Speckle", "#E7E5E4"), ("Ocean", "#1E40AF")], [], [],
     "Two 350 ml stoneware mugs with a speckled glaze that's dishwasher and microwave safe.",
     ["Set of 2 × 350 ml", "Dishwasher safe", "Microwave safe"]),
    ("w2", "Smart Ring Tracker", "Trolleywren Tech", "wearables", "💍", 29900, None, 4.3, 137, 13, "New", 1,
     [("Titanium", "#9CA3AF"), ("Gold", "#D4A017")], ["8", "9", "10", "11"], ["Gold/11"],
     "A titanium smart ring that tracks sleep, recovery and heart rate without a screen in sight.",
     ["Sleep & recovery scores", "5-day battery", "Water-resistant to 100 m"]),
    ("x2", "Everyday Cap", "Trolleywren Style", "accessories", "🧢", 2900, None, 4.5, 402, 1, None, 4,
     [("Navy", "#1E3A8A"), ("Stone", "#A8A29E")], ["S/M", "L/XL"], [],
     "Washed cotton six-panel cap with an adjustable strap and a moisture-wicking band.",
     ["Washed organic cotton", "Adjustable strap", "Moisture-wicking band"]),
    ("f2", "Waterproof Trail Boot", "Trolleywren Active", "shoes", "🥾", 16900, None, 4.5, 476, 0, None, 2,
     [("Tan", "#B45309"), ("Olive", "#4D7C0F")], ["41", "42", "43", "44"], [],
     "Waterproof hiking boot with a grippy lugged outsole and a cushioned, supportive collar.",
     ["Waterproof membrane", "Lugged grip outsole", "Cushioned collar"]),
]

BY_ID = {p[0]: p for p in P}
CAT = {c[0]: c for c in CATEGORIES}


def histogram(rating, count):
    """Star counts (5★..1★) whose mean is close to `rating`."""
    d = 5 - rating
    p4, p3, p2, p1 = 0.5 * d, 0.12 * d, 0.04 * d, 0.04 * d
    c4, c3, c2, c1 = (round(x * count) for x in (p4, p3, p2, p1))
    return [count - c4 - c3 - c2 - c1, c4, c3, c2, c1]


def dart_str(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def argb(hex_):
    return "0xFF" + hex_.lstrip("#").upper()


def to_dart():
    out = ["// GENERATED by tool/trolleywren_catalog.py: the single source of truth for the demo catalogue.",
           "// All brands and products are fictional.",
           "import '../core/domain/product.dart';", "", "const List<Product> kCatalog = [" ]
    for (pid, name, brand, cat, emoji, price, compare, rating, reviews, newness, tag, maxq, colors, sizes, unav, desc, hl) in P:
        out.append("  Product(")
        out.append(f"    id: '{pid}',")
        out.append(f"    name: {dart_str(name)},")
        out.append(f"    brand: {dart_str(brand)},")
        out.append(f"    category: ProductCategory.{cat},")
        out.append(f"    emoji: '{emoji}',")
        out.append(f"    priceCents: {price},")
        if compare:
            out.append(f"    compareAtCents: {compare},")
        out.append(f"    rating: {rating},")
        out.append(f"    reviewCount: {reviews},")
        out.append(f"    ratingHistogram: {histogram(rating, reviews)},")
        out.append(f"    newness: {newness},")
        if tag:
            out.append(f"    tag: '{tag}',")
        out.append(f"    maxPerOrder: {maxq},")
        out.append("    colors: [" + ", ".join(f"ProductColor({dart_str(n)}, {argb(h)})" for n, h in colors) + "],")
        if sizes:
            out.append("    sizes: [" + ", ".join(dart_str(s) for s in sizes) + "],")
        if unav:
            out.append("    unavailable: {" + ", ".join(dart_str(u) for u in unav) + "},")
        out.append(f"    description: {dart_str(desc)},")
        out.append("    highlights: [" + ", ".join(dart_str(h) for h in hl) + "],")
        out.append("  ),")
    out.append("];")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    repo = pathlib.Path(sys.argv[1])
    path = repo / "lib/data/catalog_data.dart"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(to_dart())
    print("wrote", path, len(P), "products")
