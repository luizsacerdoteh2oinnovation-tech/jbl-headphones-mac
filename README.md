<img src="img/logo.png" width="96" alt="Logo do Concha: um fone de ouvido com uma concha no meio">

# Concha

App para Mac que troca o modo de ruído do fone de ouvido e aumenta o volume. Antes se chamava "JBL Headphones".

- **Detecção automática:** acha sozinho o fone do catálogo pareado com o Mac, mesmo com o nome trocado.
- **Modos de ruído** em 58 dos 63 modelos do catálogo (JBL, Haylou e Samsung). Tune 520BT, 720BT, 730BT, Endurance Run 3 e Endurance Pace não têm esses modos de fábrica.
- **Booster** de 0 a +6 dB em qualquer fone (macOS 14.2 ou mais novo).
- **Segurança:** só manda comandos ao fone pareado com este Mac.

## O que já foi testado

Os 63 modelos passaram em testes com fones **simulados**. Em fone real, só Haylou S30, Haylou S40 e JBL Wave Buds 2 foram usados, em versões anteriores e no Windows.

## Instalar

Precisa do macOS 13 ou mais novo e do Xcode ou das Command Line Tools.

```bash
./make-dmg.sh arm64    # Mac com chip Apple
./make-dmg.sh x86_64   # Mac Intel
```

Abra o arquivo criado em `dist/` e arraste o Concha para Aplicativos. O app não é assinado pela Apple, então libere em Ajustes do Sistema > Privacidade e Segurança > "Abrir Mesmo Assim". Se tiver o "JBL Headphones" antigo, apague.

Antes de abrir, pareie o fone com o Mac e feche no celular o app do fabricante.

## Diagnóstico e testes

```bash
/Applications/Concha.app/Contents/MacOS/Concha --diag   # fones pareados, qual foi escolhido e o modo atual
```

O workflow `build-mac` gera os DMGs e testa o app num Mac com fones simulados (pasta `sim/`).

## Aviso

Projeto independente, sem vínculo com JBL, Haylou ou Samsung. As marcas e as fotos dos produtos pertencem a elas.
