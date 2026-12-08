# 30 Dias de Cerco

Um jogo de sobrevivência zumbi visto de cima, em Godot 4.7 (GDScript), para celular (Android e iOS) e computador. Você joga com Ruth, uma sobrevivente que invade uma prisão tomada pelos mortos com três aliados e a limpa. Depois, você comanda a prisão como base por 30 dias: distribui tarefas, reforça a cerca, posta guardas e faz saques na cidade morta em busca de sucata, comida e novos sobreviventes. As noites de horda testam as muralhas. No dia 30 chega um comboio, e o seu final depende de como você se saiu.

![A base by day](site/img/01-base-day-overview.jpg)

| | |
| --- | --- |
| ![Dusk](site/img/02-base-dusk-lamps.jpg) | ![Horde night at the fence](site/img/03-horde-night-fence.jpg) |
| ![Rain](site/img/04-rain-on-the-base.jpg) | ![Base screen](site/img/05-base-screen-projects.jpg) |
| ![Raid on a residential street](site/img/06-raid-town-residential.jpg) | ![Raid at the stadium](site/img/07-raid-stadium.jpg) |

## Origem e crédito

Este jogo é uma adaptação de **[Last Bell](https://github.com/jafforgehq/last-bell)**, de Fedja Hadziselimovic. O código original é licenciado em MIT e a arte em CC BY 4.0 (veja [`LICENSE.md`](LICENSE.md) — o crédito "Last Bell by Fedja Hadziselimovic" é obrigatório). Sobre essa base foram feitos: novo nome e identidade visual, controles de toque para celular e presets de exportação para Android e iOS.

## Rodar o jogo

Você precisa do [Godot 4.7](https://godotengine.org/download) (build padrão, sem .NET).

```bash
git clone <url-do-seu-repositorio>.git
cd 30-dias-de-cerco
godot --headless --path . --import   # só na primeira vez: importa os recursos
godot --path .                       # ou abra a pasta no editor do Godot e aperte F5
```

## Controles

**Teclado e mouse (computador):** mova com W A S D (X para correr), mire com o botão direito do mouse ou Shift, atire com o botão esquerdo, R recarrega, F golpeia, E usa o que o aviso indicar, Tab ou I abre a mochila, B abre a tela da Base. O menu Esc tem a página completa de controles.

**Toque (celular):** joystick virtual à esquerda para andar, joystick virtual à direita para mirar, e botões na tela para Atirar, Mirar, Recarregar, Agir (E), Golpear (F) e Correr. Os controles de toque aparecem automaticamente em aparelhos com tela de toque (ou com o argumento `--touch` no computador, para testar).

## Testes

```bash
godot --headless --path . --script res://tests/run.gd              # cerca de 4.400 verificações
godot --headless --path . --script res://tests/run.gd -- --only=NAME   # um arquivo só
```

## Exportar para celular

Os presets de exportação para **Android** e **iOS** estão em `export_presets.cfg`. Para exportar de verdade ainda é preciso:

- **Android:** baixar os modelos de exportação (export templates) do Godot 4.7 e ter o Android SDK com as ferramentas de build.
- **iOS:** um Mac com Xcode — o iOS não pode ser exportado a partir do Linux.

## Estrutura do projeto

| Pasta | O que tem dentro |
| --- | --- |
| `scripts/` | Código do jogo: `sim/` (regras), `prison/` (a base na prisão e os saques), `town/`, `ui/` (inclui `ui/touch_controls.gd`, os controles de toque), `render/`, `audio/` |
| `scenes/` | Cenas do Godot |
| `assets/` | Sprites, tiles, sons, fontes e dados. Os sprites são desenhados por scripts em `tools/` (Pillow, NumPy), não por serviços de imagem por IA |
| `tests/` | Suíte de testes headless |
| `tools/` | Geradores de recursos, auditorias e scripts de balanceamento |
| `docs/` | Notas de projeto, auditorias e especificações (em inglês, herdadas do projeto original) |

## Licença

Código em MIT ([`LICENSE`](LICENSE)). Arte e áudio feitos para o jogo em CC BY 4.0. Fontes em OFL, sons gravados Kenney em CC0. [`LICENSE.md`](LICENSE.md) tem a tabela completa.
