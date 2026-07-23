# rebuild_structure.ps1
# Jalankan dari root folder UAS_Information_Retrival:
#   .\rebuild_structure.ps1
#
# PERINGATAN: script ini MENGHAPUS folder book_crawler_app & scrapy_project
# yang lama lalu membangunnya ulang dari nol. Jangan jalankan kalau kamu
# sudah punya progres (hasil crawl, perbaikan manual, dll) yang belum
# di-backup, karena semua akan tertimpa versi bersih di bawah ini.
#
# Semua file di sini ditulis dengan encoding ASCII (bukan UTF8) supaya
# TIDAK ada BOM (byte order mark) yang bisa bikin error seperti:
#   - configparser.MissingSectionHeaderError (scrapy.cfg)
#   - json.decoder.JSONDecodeError: Unexpected UTF-8 BOM (books.json)

Write-Host "Menghapus struktur lama (jika ada)..." -ForegroundColor Yellow
Remove-Item -Path "book_crawler_app" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "scrapy_project" -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Membuat folder baru..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path "scrapy_project\scrapy_project\spiders" | Out-Null
New-Item -ItemType Directory -Force -Path "data" | Out-Null
New-Item -ItemType Directory -Force -Path "book_crawler_app\data" | Out-Null

# ---------- scrapy_project/scrapy.cfg ----------
@'
[settings]
default = scrapy_project.settings

[deploy]
project = scrapy_project
'@ | Set-Content -Path "scrapy_project\scrapy.cfg" -Encoding ascii -NoNewline

# ---------- scrapy_project/requirements.txt ----------
"scrapy>=2.11" | Set-Content -Path "scrapy_project\requirements.txt" -Encoding ascii -NoNewline

# ---------- scrapy_project/scrapy_project/__init__.py ----------
New-Item -ItemType File -Force -Path "scrapy_project\scrapy_project\__init__.py" | Out-Null

# ---------- scrapy_project/scrapy_project/spiders/__init__.py ----------
New-Item -ItemType File -Force -Path "scrapy_project\scrapy_project\spiders\__init__.py" | Out-Null

# ---------- scrapy_project/scrapy_project/items.py ----------
@'
import scrapy


class BookItem(scrapy.Item):
    title = scrapy.Field()
    price = scrapy.Field()
    availability = scrapy.Field()
    rating = scrapy.Field()
    link = scrapy.Field()
'@ | Set-Content -Path "scrapy_project\scrapy_project\items.py" -Encoding ascii -NoNewline

# ---------- scrapy_project/scrapy_project/pipelines.py ----------
@'
class ScrapyProjectPipeline:
    def process_item(self, item, spider):
        return item
'@ | Set-Content -Path "scrapy_project\scrapy_project\pipelines.py" -Encoding ascii -NoNewline

# ---------- scrapy_project/scrapy_project/middlewares.py ----------
@'
from scrapy import signals


class ScrapyProjectSpiderMiddleware:
    @classmethod
    def from_crawler(cls, crawler):
        s = cls()
        crawler.signals.connect(s.spider_opened, signal=signals.spider_opened)
        return s

    def process_spider_input(self, response, spider):
        return None

    def process_spider_output(self, response, result, spider):
        for i in result:
            yield i

    def process_spider_exception(self, response, exception, spider):
        pass

    def process_start_requests(self, start_requests, spider):
        for r in start_requests:
            yield r

    def spider_opened(self, spider):
        spider.logger.info("Spider opened: %s" % spider.name)


class ScrapyProjectDownloaderMiddleware:
    @classmethod
    def from_crawler(cls, crawler):
        s = cls()
        crawler.signals.connect(s.spider_opened, signal=signals.spider_opened)
        return s

    def process_request(self, request, spider):
        return None

    def process_response(self, request, response, spider):
        return response

    def process_exception(self, request, exception, spider):
        pass

    def spider_opened(self, spider):
        spider.logger.info("Spider opened: %s" % spider.name)
'@ | Set-Content -Path "scrapy_project\scrapy_project\middlewares.py" -Encoding ascii -NoNewline

# ---------- scrapy_project/scrapy_project/settings.py ----------
@'
BOT_NAME = "scrapy_project"

SPIDER_MODULES = ["scrapy_project.spiders"]
NEWSPIDER_MODULE = "scrapy_project.spiders"

ROBOTSTXT_OBEY = True

DOWNLOAD_DELAY = 1
CONCURRENT_REQUESTS_PER_DOMAIN = 4

FEED_EXPORT_ENCODING = "utf-8"

REQUEST_FINGERPRINTER_IMPLEMENTATION = "2.7"
TWISTED_REACTOR = "twisted.internet.asyncioreactor.AsyncioSelectorReactor"
'@ | Set-Content -Path "scrapy_project\scrapy_project\settings.py" -Encoding ascii -NoNewline

# ---------- scrapy_project/scrapy_project/spiders/books_spider.py ----------
@'
import scrapy


class BooksSpider(scrapy.Spider):
    name = "books"
    start_urls = ["http://books.toscrape.com/catalogue/page-1.html"]

    def parse(self, response):
        for book in response.css("article.product_pod"):
            yield {
                "title": book.css("h3 a::attr(title)").get(),
                "price": book.css(".price_color::text").get(),
                "availability": book.css(".availability::text").re_first(r"\w+"),
                "rating": book.css("p.star-rating::attr(class)")
                              .re_first(r"star-rating (\w+)"),
                "link": response.urljoin(book.css("h3 a::attr(href)").get()),
            }

        next_page = response.css("li.next a::attr(href)").get()
        if next_page:
            yield response.follow(next_page, self.parse)
'@ | Set-Content -Path "scrapy_project\scrapy_project\spiders\books_spider.py" -Encoding ascii -NoNewline

# ---------- data/books.json (placeholder, akan ditimpa hasil crawl) ----------
"[]" | Set-Content -Path "data\books.json" -Encoding ascii -NoNewline

# ---------- book_crawler_app/app.py ----------
@'
# app.py
import streamlit as st
import json
import os

DATA_PATH = "data/books.json"

st.set_page_config(page_title="Book Search (Scraped via Scrapy)", layout="wide")
st.title("Book Search (Scraped via Scrapy)")

if os.path.exists(DATA_PATH):
    with open(DATA_PATH, "r", encoding="utf-8-sig") as f:
        data = json.load(f)
else:
    st.warning("Data belum tersedia. Jalankan crawler terlebih dahulu.")
    st.stop()

query = st.text_input("Cari judul buku:", "")

if query:
    filtered = [item for item in data if query.lower() in item["title"].lower()]
    st.markdown(f"### Ditemukan {len(filtered)} hasil")
else:
    filtered = data
    st.markdown(f"### Semua hasil ({len(filtered)} buku)")

for item in filtered:
    st.markdown(f"**[{item['title']}]({item['link']})**")
    st.markdown(
        f"Price: {item['price']} | Rating: {item['rating']} | "
        f"Availability: {item['availability']}"
    )
    st.markdown("---")
'@ | Set-Content -Path "book_crawler_app\app.py" -Encoding ascii -NoNewline

# ---------- book_crawler_app/requirements.txt ----------
"streamlit>=1.32" | Set-Content -Path "book_crawler_app\requirements.txt" -Encoding ascii -NoNewline

# ---------- book_crawler_app/data/books.json (placeholder) ----------
"[]" | Set-Content -Path "book_crawler_app\data\books.json" -Encoding ascii -NoNewline

# ---------- book_crawler_app/README.md ----------
@'
# Book Search (Scraped via Scrapy)

UAS Information Retrieval (SIF502) - Genap 2025/2026
Dosen Pengampu: Teuku Rizky Noviandy, S.Kom., M.Kom.

**Nama:** Reza Pahlefi
**NIM:** 24146087

## Deskripsi

Aplikasi pencarian buku berbasis data hasil web crawling dari
books.toscrape.com menggunakan Scrapy, dengan antarmuka pencarian
dibangun menggunakan Streamlit.

## Link Akses Streamlit

<!-- TODO: isi dengan URL hasil deploy, contoh: https://book-search-reza.streamlit.app -->

## Repository

<!-- TODO: isi dengan URL repository GitHub ini -->

## Struktur Folder

book_crawler_app/
    app.py              # Aplikasi Streamlit
    data/books.json     # Data hasil crawl
    requirements.txt    # Dependensi
    README.md

## Cara Menjalankan Lokal

    pip install -r requirements.txt
    streamlit run app.py

Aplikasi akan otomatis terbuka di browser pada http://localhost:8501

## Sumber Data

Data diperoleh dengan menjalankan Scrapy spider "books" pada folder
scrapy_project/ (lihat laporan PDF untuk detail langkah crawling):

    cd scrapy_project
    pip install -r requirements.txt
    scrapy crawl books -O ../data/books.json

Hasil books.json kemudian disalin ke folder data/ pada folder
book_crawler_app/ ini sebelum di-deploy.
'@ | Set-Content -Path "book_crawler_app\README.md" -Encoding ascii -NoNewline

Write-Host "`nSelesai! Struktur folder sudah rapi:" -ForegroundColor Green
Get-ChildItem -Recurse -Name | Sort-Object