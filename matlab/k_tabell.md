# k-tabellen (kt) - vad den är och varför

Läs detta om `kt`, `kt.zb`, `kt.k1` eller `interp1` i `coil_module.m` / `coilgun.mlx` känns förvirrande.

## Kort

k är egentligen bara en formel: k(z_b) = dΛ/dz_b, alltså derivatan av samflödet genom **alla** varv i spolen
(Ö5, `k_exakt.m`). Problemet är att `k_exakt` tar ca 0,7 s per anrop, och ode45 frågar efter k tusentals gånger.
Därför räknas k ut en gång i ett antal lägen och sparas i en tabell. Sedan slår man bara upp i tabellen.
Tabellen finns **bara för att det ska gå snabbt**, fysiken är densamma.

## Hur tabellen ser ut

Två listor lika långa, plats nummer i i den ena hör ihop med plats i i den andra (som två kolumner):

| `kt.zb` (magnetens bakkant relativt spolens början) | `kt.k1` (k/N, N/A per varv) |
|---|---|
| -40,00 mm | 0,000014 |
| -10,00 mm | 0,002530 |
| -6,25 mm | 0,003729 (toppen) |
| 0 | 0 (magneten mitt i spolen) |
| +5,00 mm | -0,003620 |

201 rader, -40 till +10 mm, steg 0,25 mm. Räknas i första sektionen av `coilgun.mlx`.

## Varför N inte är med (k1 = "N = 1")

N står bara i konstanten framför integralen i k, resten är geometri. Alltså k ∝ N. Tabellen sparar k/N
(räknad med `p1.N = 1`), och varje spole gångrar med sitt eget N. Då kan N varieras per spole utan ny tabell.

Allt annat är inbakat: spolens L, r1, r2 och magneten (a, L_m, B_r). Ändras något av dem i `parameters.m`
måste tabellen räknas om, vilket sker automatiskt eftersom den räknas varje gång `coilgun.mlx` körs.

## Raden i coil_module.m

```matlab
mod.k = @(zb) N * interp1(kt.zb, kt.k1, zb - z0, 'pchip', 0);
```

Läs inifrån och ut:

1. `zb - z0`: tabellen gäller en spole som börjar vid 0. Spolen här börjar vid z0, så magnetens läge räknas om
   till avståndet från **den här** spolen. Samma tabell funkar då för alla spolar (samma geometri, olika läge).
2. `interp1(kt.zb, kt.k1, x, 'pchip', 0)`: slå upp k/N vid läget x. Ligger x mellan två tabellpunkter läses ett
   värde av mellan dem (mjuk kurva, `'pchip'`). Utanför tabellen blir svaret 0 (magneten långt borta).
3. `N *`: från k/N till k för spolens N varv.
4. `@(zb)`: gör raden till en funktion av magnetens läge. N och z0 är fasta för spolen och "bakas in" när
   modulen skapas, bara zb ändras under simuleringen.

## Exempel

Spole 2 börjar vid z0 = 15 mm, N = 90. Magnetens bakkant vid zb = 8,8 mm.
Avstånd 8,8 - 15 = -6,2 mm, tabellen ger ca 0,00373 per varv, gånger 90 = **k = 0,336 N/A**
(samma som `k_exakt` ger direkt).
