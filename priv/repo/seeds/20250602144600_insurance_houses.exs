alias HospitalManager.Repo
alias HospitalManager.InsuranceHouse

counties = [
  "Alba",
  "Arad",
  "Argeș",
  "Bacău",
  "Bihor",
  "Bistrița-Năsăud",
  "Botoșani",
  "Brașov",
  "Brăila",
  "Buzău",
  "Caraș-Severin",
  "Călărași",
  "Cluj",
  "Constanța",
  "Covasna",
  "Dâmbovița",
  "Dolj",
  "Galați",
  "Giurgiu",
  "Gorj",
  "Harghita",
  "Hunedoara",
  "Ialomița",
  "Iași",
  "Ilfov",
  "Maramureș",
  "Mehedinți",
  "Mureș",
  "Neamț",
  "Olt",
  "Prahova",
  "Satu Mare",
  "Sălaj",
  "Sibiu",
  "Suceava",
  "Teleorman",
  "Timiș",
  "Tulcea",
  "Vâlcea",
  "Vaslui",
  "Vrancea"
]

special_insurance_houses = [
  "CAS București",
  "CASAOPSNAJ",
  "CASMTCT",
  "CNAS"
]

counties
|> Enum.map(&"CAS #{&1}")
|> Enum.concat(special_insurance_houses)
|> Enum.each(fn name ->
  %InsuranceHouse{}
  |> InsuranceHouse.changeset(%{name: name})
  |> Repo.insert!(on_conflict: :nothing)
end)
