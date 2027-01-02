# OrbitLeaf Feed Sources Directory & Rules

This document defines the built-in **Starter Feed Directory** and the rules governing feeds, user-added links, and Play Store compliance in OrbitLeaf.

---

## 1. Rules (Play Store & Copyright Compliance)

1. **Off by default (Category & Source):** Every category toggle key (`Feed`, `News`, `Manga`, `Novel`, `PDF`, `Wiki`) and every built-in source starts **disabled (`false`)**. If a category's toggle key is **OFF**, that category **never appears in Hub**. Nothing is fetched or shown until the user explicitly turns a category and source on.
2. **Permissive & open sources only:** Built-in directory entries must be **public domain**, **Creative Commons / open-access**, or **official public RSS/Atom/OPDS feeds**.
   - **Never** add pirated/unauthorized manga, novel, comic, or paywalled sites to the built-in directory.
   - **Never** include a self-updater APK downloader or ad/paywall-stripping logic.
3. **User-added links:** Users can add their own RSS, Atom, OPDS, PDF, manga, novel, wiki, or news links via the `+` button in **Profile → Feed**. User-added links are stored **locally on-device only**, and users are responsible for the sources they choose to add.
4. **Clear attribution:** Every feed entry must display the source/author name and link to the original publisher URL.
5. **Automatic categorization (no manual filters):** OrbitLeaf automatically separates sources into categories (`Feed`, `News`, `Manga`, `Novel`, `PDF`, `Wiki`) based on the selected category or URL heuristics.

---

## 2. Built-In Starter Sources (All OFF by Default)

| Name | Author / Publisher | Category | License / Terms | Official Site | Feed / OPDS URL |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Project Gutenberg | Project Gutenberg | Novel | Public Domain | https://www.gutenberg.org/ | https://www.gutenberg.org/ebooks.opds/ |
| Standard Ebooks | Standard Ebooks | Novel | CC0-1.0 / Public Domain | https://standardebooks.org/ | https://standardebooks.org/feeds/opds |
| Internet Archive Texts | Internet Archive | Novel | Public Domain / Open | https://archive.org/ | https://archive.org/services/collection-rss.php?collection=texts |
| Feedbooks Public Domain | Feedbooks | Novel | Public Domain | https://www.feedbooks.com/publicdomain | https://www.feedbooks.com/publicdomain/catalog.atom |
| Wikipedia Featured | Wikimedia Contributors | Wiki | CC BY-SA 4.0 | https://en.wikipedia.org/ | https://en.wikipedia.org/w/api.php?action=featuredfeed&feed=featured&feedformat=atom |
| Wikibooks | Wikimedia Contributors | Wiki | CC BY-SA 4.0 | https://en.wikibooks.org/ | https://en.wikibooks.org/w/api.php?action=featuredfeed&feed=featured&feedformat=atom |
| ArchWiki | Arch Linux Contributors | Wiki | Open Wiki / Official | https://wiki.archlinux.org/ | https://wiki.archlinux.org/index.php?title=Special:RecentChanges&feed=atom |
| NASA Breaking News | NASA | News | Public Domain (US Gov) | https://www.nasa.gov/ | https://www.nasa.gov/news-release/feed/ |
| NOAA News | NOAA | News | Public Domain (US Gov) | https://www.noaa.gov/ | https://www.noaa.gov/news-releases/feed |
| UN News | United Nations | News | Public / Official RSS | https://news.un.org/ | https://news.un.org/feed/subscribe/en/news/all/rss.xml |
| Rust Blog | The Rust Project | Feed | MIT / Apache-2.0 | https://blog.rust-lang.org/ | https://blog.rust-lang.org/feed.xml |
| Flutter Blog | Flutter Team | Feed | BSD-3-Clause / Official | https://blog.flutter.dev/ | https://medium.com/feed/flutter |
| Pepper&Carrot | David Revoy | Manga | CC BY 4.0 | https://www.peppercarrot.com/ | https://www.peppercarrot.com/en/rss |
| xkcd | Randall Munroe | Manga | CC BY-NC 2.5 | https://xkcd.com/ | https://xkcd.com/atom.xml |
| Internet Archive Comics | Internet Archive | Manga | Public Domain / Open | https://archive.org/details/comics | https://archive.org/services/collection-rss.php?collection=comics |
| arXiv CS.AI Papers | Cornell University / Authors | PDF | Open Access | https://arxiv.org/ | https://rss.arxiv.org/rss/cs.AI |
| arXiv Physics | Cornell University / Authors | PDF | Open Access | https://arxiv.org/ | https://rss.arxiv.org/rss/physics |
| DOAJ Open Access | DOAJ | PDF | Open Access (CC) | https://doaj.org/ | https://doaj.org/feed |
