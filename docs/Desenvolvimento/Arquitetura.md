# Arquitetura

A raiz de recursos do Godot é [Game](../../Game/). O arquivo [project.godot](../../Game/project.godot) define a cena inicial e os serviços globais. A execução pelo editor exige recompor os recursos externos nos caminhos originais.

1. [Tela inicial](../../Game/tile_screen/) abre a seleção de jornadas.
2. [SaveManager](../../Game/00_global/save_manager.gd) lê os quatro espaços e verifica arquivos de recuperação.
3. [Mapa](../../Game/00_global/world_map/) relaciona salas e requisitos de travessia. [Player](../../Game/player/) concentra a movimentação e os estados de ação.
4. [Memórias](../../Game/00_global/lore/) controla a narrativa e o diário. O [epílogo](../../Game/levels/epilogue.gd) coordena a homenagem, os créditos e o resumo.

Parte dos inimigos da campanha depende de [enemy_lab](../../Game/tests/enemy_lab/). Essa pasta também contém recursos de execução.
