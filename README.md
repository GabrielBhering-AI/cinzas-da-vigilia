# Cinzas da Vigília

**Gabriel Oliveira Bhering** · UFOP · Design e Desenvolvimento de Jogos · 2º período · 2026

Um cavaleiro sem memória atravessa duas regiões interligadas para descobrir o que jurou proteger. Ao derrotar guardiões, ele recupera habilidades que abrem caminhos em salas já visitadas. As lembranças encontradas pelo caminho influenciam a homenagem final.

**Classificação indicativa sugerida pelo autor — 12 anos.** Violência fantasiosa e inimigos de aparência assustadora.

## Jogar no Windows

Baixe o ZIP indicado no [LEIAME](LEIAME.txt), extraia todos os arquivos e abra **Cinzas da Vigília.exe**. Escolha uma jornada vazia. A versão de avaliação usa o renderizador Compatibility do Godot 4.7.2 com OpenGL 3.3.

Comece pelo Limiar das Cinzas. Use A e D para andar, Espaço para saltar, X para atacar e E para interagir. Salve junto à chama. Abra o mapa com M, o inventário com I e o diário com J. O LEIAME reúne os demais comandos, os vídeos e as instruções de avaliação.

## Código para revisão

A campanha inclui 38 salas, 14 melhorias, seis lembranças e duas passagens secretas.

- `tile_screen/` contém o menu e a seleção de jornadas.
- `00_global/` controla o progresso, o mapa, as memórias e as preferências.
- `player/` reúne os movimentos e as habilidades do cavaleiro.
- `levels/` contém o tutorial, as regiões e o epílogo.
- `general/` reúne inimigos, chefes e efeitos.
- `tests/` inclui testes e dependências da campanha em `enemy_lab/`.

Esta cópia de revisão contém código GDScript, shaders, cenas e dados. A execução pelo editor requer os recursos gráficos, fontes e áudios do projeto completo. Para avaliar a campanha, use a edição Windows.

## Créditos

Base técnica de Michael Games (Metroidvania Forge). Desenvolvimento em Godot, assistência de ChatGPT e Codex, trilha com Stable Audio 3 e efeitos com ElevenLabs. Consulte as [atribuições e condições por recurso](CREDITOS_E_LICENCAS.txt) e os [avisos do Godot e dependências](GODOT_COPYRIGHT.txt).
