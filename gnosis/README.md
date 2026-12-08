# Open Price GNOSIS Data Repository

---

## 📅 Available Datasets

| Dataset                | Start Date Available       | End Date Available     | CSV File                                          |
|------------------------|----------------------------|------------------------|---------------------------------------------------|
| **Chainlink GNO/USD**  | 2022-01-06 14:26:05 UTC    | N/A| `data/chainlink_gno_usd.csv`                      |    

Extraction date and time are taken from the CSV file’s last modification timestamp.

*(More datasets coming soon: Uniswap V2, etc.)*

---

## 🗂 CSV Structure: `chainlink_gno_usd.csv`

This file contains hourly Ether prices in USD from the Chainlink oracle on the Ethereum Mainnet.

| Column             | Type    | Description                                                                                     |
|--------------------|---------|-------------------------------------------------------------------------------------------------|
| `global_round_id`  | uint80  | Global round identifier (`phase << 64 | aggregator_round_id`)                                   |
| `phase`            | int     | Chainlink contract phase identifier                                                             |
| `aggregator_round` | int     | Round identifier within the given phase                                                         |
| `datetime_utc`     | string  | Update timestamp in `YYYY-MM-DD HH:MM:SS` format (UTC)                                          |
| `price`            | float   | GNO/USD price (converted from the integer returned by Chainlink, which is scaled by 10⁸)        |


---

## 🛠️ Auto-Generating the README

We use a Jinja2 template plus a Python script to inject the extraction date automatically based on the CSV’s last-modified timestamp

---

## 🧾 License

The extraction code (the `scripts/` folder) is licensed under the [MIT License](../LICENSE); the data (the CSV  
files) and this documentation under the [Creative Commons Attribution-ShareAlike 4.0 International License (CC BY-SA 4.0)](https://creativecommons.org/licenses/by-sa/4.0/).  

You are free to use, adapt, and share, including for commercial purposes, **as long as you credit the original authors
and distribute your adaptations under the same license**:  
**HES-SO / HEG Geneva / Deep Mining Lab / FairOnChain / Open Price ETH**

If you use these data, please cite: N. Tovanich, M. I. Sas, C. Lebrun, M. Thadthapong, W. J. Knottenbelt, A. Gaudinat
and M. Mattavelli, "SoK: Unified Blockchain Data Structure", in *2025 7th International Conference on Blockchain
Computing and Applications (BCCA)*, IEEE, 2025, pp. 310–325,
doi:[10.1109/BCCA66705.2025.11229695](https://doi.org/10.1109/BCCA66705.2025.11229695).