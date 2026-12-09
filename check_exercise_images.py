
import re
import difflib
from pathlib import Path

ROOT = Path(__file__).resolve().parent

# Locate Dart file
matches = list(ROOT.rglob("exerciselist.dart"))

if not matches:
    raise FileNotFoundError("Could not find exerciselist.dart!")

DART_FILE = matches[0]

# Automatically locate assets/images
IMAGE_DIR = None

for folder in [ROOT, *ROOT.parents]:
    candidate = folder / "assets" / "images"

    if candidate.is_dir():
        IMAGE_DIR = candidate
        break

if IMAGE_DIR is None:
    raise FileNotFoundError(
        "Could not find assets/images. Check your Flutter project structure."
    )

print("Dart file:", DART_FILE)
print("Images folder:", IMAGE_DIR)

# Read Dart file
content = DART_FILE.read_text(encoding="utf-8")

# Get available image filenames
available_files = [
    p.name for p in IMAGE_DIR.iterdir() if p.is_file()
]

available_lower = {name.lower(): name for name in available_files}



missing = []
checked = 0

# Check each line containing imagePath
for line_no, line in enumerate(content.splitlines(), start=1):

    # Ignore commented-out exercises
    if line.strip().startswith("//"):
        continue

    match = re.search(r"imagePath:\s*'([^']+)'", line)

    if not match:
        continue

    image_path = match.group(1)
    full_path = ROOT / image_path
    filename = Path(image_path).name

    checked += 1

    if full_path.is_file():
        continue

    # Check for capitalization mismatch
    if filename.lower() in available_lower:
        suggestion = available_lower[filename.lower()]
        reason = "CAPITALIZATION MISMATCH"

    else:
        # Find closest matching filename
        suggestions = difflib.get_close_matches(
            filename,
            available_files,
            n=3,
            cutoff=0.45
        )

        if suggestions:
            suggestion = ", ".join(suggestions)
            reason = "POSSIBLE SPELLING MISTAKE"
        else:
            suggestion = "No similar filename found"
            reason = "IMAGE NOT FOUND"

    missing.append((line_no, image_path, reason, suggestion))


# Print results
print("\n========== EXERCISE IMAGE CHECK ==========")
print(f"Total image references checked: {checked}")
print(f"Missing / incorrect images: {len(missing)}")

if not missing:
    print("\nAll exercise images exist!")
else:
    print("\nMISSING OR INCORRECT IMAGES:\n")

    for line, path, reason, suggestion in missing:
        print(f"Line {line}: {reason}")
        print(f"  Referenced: {path}")
        print(f"  Suggestion: {suggestion}")
        print("-" * 55)

print("\n==========================================")
