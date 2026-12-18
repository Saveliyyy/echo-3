"""Optional end-to-end check of the committed offline page."""
from pathlib import Path
import os
from playwright.sync_api import sync_playwright


with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH"))
    for width in (1140, 390):
        page = browser.new_page(viewport={"width": width, "height": 800})
        numbers = iter(["5", "bad", "-2", "7", "0"])
        results = []

        def respond(dialog):
            if dialog.type == "prompt":
                dialog.accept(next(numbers))
            else:
                results.append(dialog.message)
                dialog.accept()

        page.on("dialog", respond)
        page.goto(Path(__file__).with_name("sums.html").resolve().as_uri())
        page.locator("#start").click(timeout=5000)
        assert page.locator("#triangle").inner_text() == "55"
        assert results == ["Сумма = 10"]
        assert page.locator("#result").inner_text() == "10"
        page.locator("#n").fill("4")
        assert page.locator("#triangle").inner_text() == "10"
        assert page.evaluate("document.body.scrollWidth <= window.innerWidth")
        page.close()
    browser.close()
print("Chromium OK: prompt validation, alert, n input, desktop and mobile layouts")
