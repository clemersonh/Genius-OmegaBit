# Genius OmegaBit — Release v1.0.0

## 1. Arquivo de distribuição

- **Arquivo:** `genius_completo.rbf`
- **Formato:** Raw Binary File (RBF)
- **Tamanho:** 368.011 bytes
- **FPGA de destino:** Intel Cyclone IV E EP4CE6E22C8

## 2. Finalidade

Arquivo de configuração da FPGA para programação do projeto Genius OmegaBit.

## 3. Programação da FPGA

Utilizar um programador USB-Blaster compatível e o openFPGALoader.

Comando de programação:

```powershell
openFPGALoader -c usb-blaster --freq 100000 --write-sram .\genius_completo.rbf
```

A programação SRAM é volátil. Após desligar a alimentação da FPGA, será necessário programá-la novamente, salvo se houver configuração não volátil independente.

## 4. Ferramentas utilizadas

- Intel Quartus Prime Lite 25.1
- openFPGALoader

## 5. Verificação de integridade

**Algoritmo:** SHA-256

**Hash:**

`2A30C641DDFAFC30C1C5E3E8A640B2C6B380316929DE15C53D4320B4066A84E1`

A cópia do arquivo RBF foi comparada com o original e apresentou hashes idênticos em 19/12/2026.

## 6. Observação

A verificação de integridade confirma que o arquivo distribuído é idêntico ao arquivo de origem. Isso não substitui a validação funcional da versão no hardware.