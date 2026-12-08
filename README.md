# 🧭 Open Price is an open-data initiative providing a standardized, continuously updated historical dataset of crypto-asset prices from on-chain sources (e.g., Chainlink, Uniswap V3). Fully compliant with FAIR principles, it empowers researchers and developers with transparent, reproducible insights into the price dynamics of various blockchain ecosystems.

## 🧾 Repository Explanations

In the folders corresponding to each blockchain (e.g., "eth"), you will find the various scripts used to extract the data, as well as the script that generated the README.md file from the README.tpl.md template.
The docs folder contains information related to the web pages for each blockchain.


## 🛠️ Backfilling a Chainlink feed

`tools/merge_chainlink_rounds.py` adds to a Chainlink CSV the rounds it is missing, for example the rounds of an old aggregator phase. First re-extract the feed from an old date into a working folder (never into `data/`), then merge:

```bash
python3 scripts/chainlink_eth_usd.py --debut 1546300800      # writes data/chainlink_eth_usd_last.csv (run it in a scratch copy)
python3 tools/merge_chainlink_rounds.py <re-extraction.csv> <data.csv>                               # dry run
python3 tools/merge_chainlink_rounds.py <re-extraction.csv> <data.csv> --apply --backup-dir <dir>    # merge
```

Rounds already present must be identical, existing lines are kept as they are, and new rounds are inserted in chronological order. Rounds newer than the last line are left to the daily extraction. Rounds of a replaced aggregator that was later destroyed are read at the last block where it still answered (archive node), and their `rpc_method_used` says which block (`eth_call:getRoundData@block:<n>`).

## 📂 Accessing CSV Data by Blockchain

You can visit the following portal, which redirects to each individual blockchain’s data repository for downloading CSV files:  
🔗 [https://fair.deepmining.ch/](https://fair.deepmining.ch/)

### Download from a script

The CSV files sit in a public File Browser folder (https://files.deepmining.ch/files/ethereum/prices/): a browser needs no account. A script first asks for an anonymous token, then sends it in the `X-Auth` header:

```bash
TOKEN=$(curl -fsS -X POST https://files.deepmining.ch/api/login -H 'Content-Type: application/json' -d '{}')
curl -fsS -H "X-Auth: $TOKEN" -O https://files.deepmining.ch/api/raw/ethereum/prices/chainlink_eth_usd.csv
```

In each blockchain folder (e.g., `eth`), you will find the scripts used to extract the data, as well as the script used to generate the `README.md` from the `README.tpl.md` template.

The file `README.md` provides:  
- **Available date ranges** for which price data is provided  
- **Extraction methods** and on-chain data sources (e.g., Chainlink, Uniswap V3)  
- **File structure** and naming conventions (e.g., `protocol_token1_token2.csv`)  
- **Update frequency** (hourly, daily, or real-time feeds) and any known data caveats  


In the `docs` folder, you will find information related to the web pages for each blockchain.

---

### 📈 About Open Price

- 🔍 **FAIR Compliance**  
  - **Findable**: Clear folder hierarchy, metadata tags in CSV headers  
  - **Accessible**: public HTTPS folder; no account in a browser, an anonymous token for a script (see "Download from a script" below)  
  - **Interoperable**: Uniform CSV schema across all blockchains  
  - **Reusable**: Detailed provenance and extraction scripts provided  

- 🌐 **Data Sources & Coverage**  
  - **Oracles**: Chainlink feeds for major assets 
  - **DEX Pools**: Uniswap V3 for on-chain liquidity-based pricing  

- 💡 **Use Cases**  
  - Backtesting quantitative trading strategies  
  - Academic research on price formation and volatility  
  - Building dashboards or analytics tools with up-to-the-minute and historical data  

Feel free to clone or fork any of the extraction scripts, contribute improvements, or integrate the datasets directly into your workflows for a transparent, reproducible view of blockchain price dynamics.  


## 🧾 License

`SPDX-License-Identifier: MIT` for the code, `SPDX-License-Identifier: CC-BY-SA-4.0` for the data and the documentation.

- **Extraction code** (the `scripts/` folder of each asset, `tools/`, Dockerfiles and entrypoints): MIT License, see [`LICENSE`](LICENSE).
- **Datasets** (the CSV files published at <https://files.deepmining.ch/files/ethereum/prices/>) **and documentation** (the README files and the `docs/` site): Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0), see [`LICENSES/CC-BY-SA-4.0.txt`](LICENSES/CC-BY-SA-4.0.txt). You may share and adapt them, including for commercial purposes, as long as you give appropriate credit and distribute your adaptations under the same license.

### 📚 How to cite

If you use these datasets, please cite the FairOnChain article:

> N. Tovanich, M. I. Sas, C. Lebrun, M. Thadthapong, W. J. Knottenbelt, A. Gaudinat and M. Mattavelli,
> "SoK: Unified Blockchain Data Structure", in *2025 7th International Conference on Blockchain Computing and
> Applications (BCCA)*, IEEE, 2025, pp. 310–325, doi:[10.1109/BCCA66705.2025.11229695](https://doi.org/10.1109/BCCA66705.2025.11229695).

```bibtex
@inproceedings{tovanich2025sok,
  author    = {Tovanich, Natkamon and Sas, Madalina I. and Lebrun, Christophe and Thadthapong, Munthitra and Knottenbelt, William J. and Gaudinat, Arnaud and Mattavelli, Marco},
  title     = {{SoK}: Unified Blockchain Data Structure},
  booktitle = {2025 7th International Conference on Blockchain Computing and Applications (BCCA)},
  publisher = {IEEE},
  year      = {2025},
  pages     = {310--325},
  doi       = {10.1109/BCCA66705.2025.11229695}
}
```

The extraction software itself is described in [`CITATION.cff`](CITATION.cff) (GitHub shows it as "Cite this repository").

### Earlier versions

Until December 2026, the data and the documentation were published under CC BY 4.0 (see [`LICENSES/CC-BY-4.0.txt`](LICENSES/CC-BY-4.0.txt)); that grant remains valid for the copies obtained under it, including the data version `a87252328cd8246d` described below. Versions of this repository up to commit `01752d1e67` were distributed under CC BY 4.0 as a whole (`LICENSE.txt`, and the `SPDX-License-Identifier: CC-BY-4.0` line at the top of each script); that grant remains valid for those versions.

## 🔁 Recovering the data version of a publication

The CSV files are living files: new rows are appended every day, existing rows are never rewritten. A past version of a file is therefore the beginning of the current file. For the version evaluated in the OpenPrice article (`a87252328cd8246d`, 2026-11-02), [`docs/versions/a87252328cd8246d/`](docs/versions/a87252328cd8246d/) gives, for each of the 31 files, the number of bytes of that version and their SHA-256:

```bash
# first N bytes of the living file = the file as it was in version a87252328cd8246d
head -c <octets_de_la_version> eth_usdc_uniswap_v3_005.csv | sha256sum    # must equal sha256_de_la_version
```

The same folder holds the manifest the API published for that version (`GET /v3/datasets/versions/a87252328cd8246d`).

### 🌐 About Website

## Jekyll Installation

If you don't have Jekyll installed yet, follow these steps:

### On Ubuntu (or Windows WSL)

```bash
sudo apt update
sudo apt install ruby-full build-essential zlib1g-dev
gem install jekyll bundler

jekyll new my-site
cd my-site
bundle exec jekyll serve
```
