# Lasers

## Cena de demonstração e testes

Abra `componentes/laser_patterns_test.tscn` e execute a cena com F6.
Os nove painéis mostram ciclo independente, delay desligado, delay ligado,
simultâneos, alternados, sequência, bloqueio por plataforma móvel, laser
móvel/diagonal e botões por contato. As etiquetas indicam OFF, AVISO e ON.

O astronauta atravessa os botões automaticamente. Os controles inferiores
permitem simular morte/reinício, saída/retorno à tela e iniciar/parar o grupo.
Usar o controle manual do grupo interrompe o percurso automático do astronauta
até reiniciar ou entrar novamente na tela, para não sobrescrever sua escolha.

Testes repetíveis, executados a partir da pasta do projeto:

```text
godot --headless --path . --script res://componentes/tests/laser_behavior_checks.gd
godot --headless --path . --script res://componentes/tests/laser_patterns_checks.gd
godot --headless --path . --script res://componentes/tests/laser_persistence_checks.gd
```

O segundo teste acompanha vários ciclos reais de física e os contatos do
astronauta, além de conferir a sincronização, a sequência e os obstáculos móveis.
O terceiro salva e reabre a demonstração três vezes e confere se os marcadores
e as instâncias editáveis foram preservados.

## Laser independente

1. Instancie `componentes/laser.tscn` dentro da `screen_N` correspondente.
2. Para mover os marcadores `Start` e `End`, habilite **Editable Children**
   (Filhos editáveis) na instância do laser e posicione os dois emissores.
   Ao editar lasers dentro de uma instância de grupo, habilite essa opção no
   grupo também. Isso preserva os ajustes dos marcadores ao salvar a cena.
3. Configure `Off Time`, `Warning Time` e `On Time` no Inspector.

O feixe sai das duas extremidades. Paredes, portas fechadas e plataformas
móveis interrompem cada lado automaticamente. A máscara `Obstacle Mask`
usa a camada 3 (valor 4), a mesma dos sólidos do projeto. O jogador está
na camada 1. As áreas de botão e de combustível não bloqueiam o laser.

O comprimento e a colisão são calculados automaticamente, inclusive ao
mover ou rotacionar o laser. Os marcadores, emissores e o feixe completo
ficam visíveis no editor; o recorte pelos obstáculos ocorre durante o jogo.

## Ciclo e delay

- `Mode = Cycling`: desligado → aviso sem dano → ligado e letal → repetição.
- `Mode = Always On`: fica ligado depois do delay inicial.
- `Initial Delay`: espera antes de entrar no modo escolhido.
- `Delay Starts On`: determina se o feixe fica ligado e letal durante essa espera.
- `Start Enabled = false`: espera um botão iniciar o ciclo.
- Tempos zero pulam a respectiva etapa. Se todos os tempos do ciclo forem zero,
  o feixe fica desligado.

Sair da tela esconde os feixes e interrompe a contagem. Voltar à tela ou morrer
restaura a configuração inicial dos lasers, dos grupos e dos botões de laser.
Coloque esses nós sob a `Screen` correspondente para esse controle automático.

## Grupos

1. Instancie `componentes/laser_group.tscn` dentro da tela.
2. Coloque instâncias de `laser.tscn` como filhas do grupo.
3. Configure os tempos e o modo no grupo, que usa um relógio comum.
4. Escolha `Pattern`:
   - `Manual`: use `Phase Offset` de cada laser para atrasar seu início.
   - `Simultaneous`: todos usam a mesma fase (deixe os offsets individuais em zero).
   - `Alternating`: índices pares e ímpares ficam separados por meio ciclo.
   - `Sequence`: cada laser começa `Sequence Step` segundos depois do anterior.

A ordem dos lasers na árvore define os índices. `Phase Offset` pode somar
um atraso adicional a qualquer padrão. O feixe fica desligado enquanto aguarda
seu deslocamento inicial. Grupos aninhados têm relógios independentes.

Também é possível atribuir `Group` explicitamente. Para usar os padrões
automáticos por índice, mantenha os lasers como descendentes desse grupo.
Lasers sem grupo funcionam com seus próprios tempos.

## Botões

Instancie `componentes/laser_button.tscn` dentro da tela e preencha `Targets`
com lasers ou grupos. O contato do jogador ativa o botão uma vez por tentativa.

- `Action = Stop`: interrompe o ciclo e desliga os feixes.
- `Action = Start`: reinicia a contagem do alvo. `Start Mode` permite usar
  sua configuração original, iniciar um ciclo ou manter sempre ligado.
- Ao controlar um grupo, configure o modo no grupo ou no botão que o inicia.
  Os integrantes compartilham esse modo e os tempos do grupo.
- `Color` altera a cor do botão. Ele reutiliza os sprites dos botões atuais,
  mas não interfere nos botões das portas.

## Compatibilidade

`componentes/laser_shooter.tscn` mantém o UID e os campos antigos. Instâncias
existentes continuam usando seus marcadores, emissores e tempos anteriores,
agora com recorte dinâmico e colisão automática. Os polígonos externos antigos
ficam desativados, sem afetar outras áreas letais. Não é necessário redesenhar
as fases antigas. Para novas montagens, use `laser.tscn`.
