# FIM DO MUNDO ARENA (Roblox)

Versão Roblox do Doomzinho FPS 2.0: arena multiplayer com PvE cooperativo e PvP valendo ficha.
Tudo é construído por código quando o servidor inicia, então o mapa vem "vazio" no Studio e aparece ao dar Play.

## Como o jogo funciona

- **Rodadas em ciclo**: intervalo de 15 s → **Sobrevivência** (PvE, grátis: 3 ondas de monstros, chefão na
  última) → intervalo → **PvP todos contra todos** (custa 1 ficha; 2 min 30 s ou 15 abates) → de novo.
  O PvP só acontece com pelo menos 2 jogadores com ficha; se não, a ficha é devolvida e volta o PvE.
- **Fichas**: todo jogador começa com 3. Recarga grátis de 1 a cada 20 min até 3. Compra de +3 com Robux
  (Developer Product). Quem não tem ficha assiste o PvP da arquibancada.
- **Vencedor do PvP** ganha +1 vitória no ranking (coluna "Vitorias"). Não ganha ficha: assim a ficha é só a
  "moeda do fliperama" e não vira aposta.
- **Armas**: 1 Pistola, 2 Escopeta, 3 Metralhadora (Q ou rodinha troca). Todo tiro é conferido no servidor.
- **Monstros**: Capetinha, Brutamonte, Olhudo (atira bolas de fogo) e o Chefão. Morrem se desmanchando em
  blocos, sem sangue.
- **Controles**: clique atira, 1/2/3/Q/rodinha trocam de arma, **B** abre a compra de fichas. No celular
  aparecem os botões TIRO e ARMA.

## Publicar (≈10 minutos)

1. Instale o **Roblox Studio** (create.roblox.com) e entre na sua conta.
2. Abra `build/FimDoMundoArena.rbxlx` (dois cliques ou File → Open from File).
3. Aperte **Play** para testar sozinho. Para testar PvP: aba **Test** → *Clients and Servers* → 2 jogadores → Start.
4. **File → Publish to Roblox**, dê o nome e publique.
5. Na página do jogo (Creator Hub): **Game Settings → Security → Enable Studio Access to API Services**
   (sem isso as fichas não são salvas nos testes do Studio; no jogo publicado elas salvam).
6. **Monetização**: Creator Hub → seu jogo → *Monetization → Developer Products* → crie "+3 Fichas" com o
   preço que quiser → copie o **ID** e cole em `Config.TOKEN_PRODUCT_ID` (ReplicatedStorage → Shared →
   Config). Publique de novo.
7. **Sons e música** (opcional): Creator Hub → *Audio* → envie os arquivos de `assets/` → copie cada ID e
   cole em `Config.SOUNDS` / `Config.MUSIC` como `"rbxassetid://NUMERO"`. Publique de novo.
8. Em *Game Settings → Basic Info*: preencha a classificação de idade (questionário de conteúdo), gênero
   "Shooter", e deixe o jogo **Public**.

## Editar o código

Os scripts estão em `src/` e viram o `.rbxlx` com [Rojo](https://rojo.space): `rojo build default.project.json -o build/FimDoMundoArena.rbxlx`.
Para editar direto no Studio, altere os scripts lá (ServerScriptService → Server, StarterPlayerScripts → Client,
ReplicatedStorage → Shared → Config). Todos os números do jogo estão em `Config`.

## O que não foi testado

O código foi escrito e checado (sintaxe e lint) fora do Roblox; ele **ainda não rodou no Studio**. Espere
ajustes no primeiro teste: altura dos monstros, velocidade, dano, posição da arma na tela. Para cada erro, a
janela **Output** do Studio mostra arquivo e linha.
