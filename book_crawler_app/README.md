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
app.py # Aplikasi Streamlit
data/books.json # Data hasil crawl
requirements.txt # Dependensi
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
