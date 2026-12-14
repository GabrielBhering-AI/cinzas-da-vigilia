# Cinzas da Vigília

Projeto de Design e Desenvolvimento de Jogos da UFOP, desenvolvido por Gabriel Oliveira Bhering no 2º período de 2026.

Um cavaleiro sem memória desperta em um reino onde a morte perdeu seu curso. Para descobrir o que jurou proteger, ele precisa enfrentar os guardiões e voltar a lugares conhecidos com novas habilidades.

[Baixar para Windows](https://drive.google.com/file/d/1hYVw4HtuRk_5uocgwqe-ZEgbaANurBcQ/view) · [Assistir à gameplay](https://youtu.be/0bn_92vlYLY) · [LEIAME](LEIAME.txt)

## Como jogar

1. Extraia o ZIP e abra **Cinzas da Vigília.exe** em um computador com Windows de 64 bits.
2. Escolha uma jornada vazia. No Limiar das Cinzas, caminhe com **A** e **D**, salte com **Espaço** e ataque com **X**.
3. Aproxime-se da chama e pressione **E** para salvar. Use a mesma tecla para abrir portas e acionar alavancas.
4. Consulte o mapa com **M**. Quando conquistar uma habilidade, volte aos caminhos que ficaram fora de alcance. Use **F** para se curar.

A campanha termina no Salão do Trono. As lembranças recuperadas influenciam a homenagem final.

**Classificação sugerida pelo autor — 12 anos**, por violência fantasiosa e inimigos de aparência assustadora.

## Onde encontrar cada parte

| Pasta | Conteúdo |
|---|---|
| [Game](Game/) | [Projeto Godot](Game/project.godot), [personagem](Game/player/), [salas](Game/levels/) e [testes](Game/tests/) |
| [Art](Art/) | [Tela inicial](Art/Screenshots/Titulo.png) e [alavanca do Baluarte](Art/Screenshots/Alavanca.png) |
| [Design](docs/Design/) | [GDD](docs/Design/GDD.md), [história](docs/Design/Historia.md), [personagens](docs/Design/Personagens.md) e [mecânicas](docs/Design/Mecanicas.md) |
| [Desenvolvimento](docs/Desenvolvimento/) | [Arquitetura](docs/Desenvolvimento/Arquitetura.md), [áudio](docs/Desenvolvimento/Audio.md), [testes](docs/Desenvolvimento/Testes.md) e [histórico](docs/Desenvolvimento/DevLog.md) |
| [Entregas](docs/Entregas/) | [Protótipo da etapa 7](docs/Entregas/Etapa_7/) e [demo da etapa 8](docs/Entregas/Etapa_8/) |
| [Créditos](docs/Creditos/) | [Autores e licenças](docs/Creditos/CREDITOS_E_LICENCAS.txt) e [Godot](docs/Creditos/GODOT_COPYRIGHT.txt) |

## Desenvolvimento

O jogo usa Godot 4.7.2 e GDScript. A cópia de revisão depende das imagens, fontes e faixas de áudio externas ao repositório. Para jogar, use o pacote Windows.

## Referências de design

O projeto segue a estrutura de exploração dos metroidvanias. O [GDD](docs/Design/GDD.md) descreve como o mapa, as habilidades e as lembranças orientam o retorno a salas anteriores. A base técnica é Metroidvania Forge, de Michael Games.
