"""Optional end-to-end UI test. python -m playwright install chromium"""
import os
from pathlib import Path
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
html = (root / "zig-out/web/Echo-3.html").as_uri()
routes = (root / "src/game/routes.txt").read_text().splitlines()
keys = dict(zip(".URDL", ("Space","ArrowUp","ArrowRight","ArrowDown","ArrowLeft")))

def ready(page):
    page.goto(html)
    page.wait_for_function("document.querySelector('canvas').onclick !== null", timeout=10000)
    assert page.locator("#fail").is_hidden()

def announce(page):
    return page.locator("#announce").text_content()

def tap(page,code):
    page.locator(f'button[data-action="{code}"]').tap()

with sync_playwright() as pl:
    browser = pl.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width":1200,"height":820}, reduced_motion="reduce")
    errors=[]
    page.on("pageerror",lambda e: errors.append(e))
    ready(page)
    page.keyboard.press("F1")
    assert "закрыть правила" in announce(page)
    page.keyboard.press("F1")
    page.locator("canvas").click(position={"x":955,"y":490})
    assert "Ход 1." in announce(page)
    page.keyboard.press("KeyZ")
    assert "Ход 0." in announce(page)
    for i,route in enumerate(routes):
        for ch in route:
            page.keyboard.press(keys[ch])
        assert f"Сектор {i+1}." in announce(page) and "Стыковка!" in announce(page)
        page.keyboard.press("Enter")
    assert "Все секторы пройдены" in announce(page)
    assert page.evaluate('JSON.parse(localStorage.getItem("echo3.v1"))') == list(map(len,routes))
    mobile = browser.new_page(viewport={"width":390,"height":844},has_touch=True,is_mobile=True)
    mobile.on("pageerror",lambda e: errors.append(e))
    ready(mobile)
    tap(mobile,10)
    assert mobile.locator("#brief").is_visible()
    mobile.locator("#brief").tap()
    for _ in range(6):
        tap(mobile,2)
    assert mobile.locator("#queue b").all_text_contents() == ["→"]*3
    for _ in range(3):
        tap(mobile,0)
    assert "Стыковка!" in announce(mobile)
    mobile.locator("canvas").tap(position={"x":165,"y":212})
    assert "Сектор 2." in announce(mobile)
    tap(mobile,7)
    assert "Сонар рекомендует" in announce(mobile)
    assert not errors,errors
    browser.close()
    print("OK: 12 sectors, keyboard, mouse, scores, portrait touch and hint")
