###############################################################################
##                                                                           ##
##               MODELO BASE PARA CRIAÇÃO DE MAPAS NO R                     ##
##                                                                           ##
##   Este script é um modelo comentado e mastigado para você entender        ##
##   cada etapa da construção de um mapa científico com R.                   ##
##                                                                           ##
##   Baseado no mapa do artigo:                                              ##
##   https://www.nature.com/articles/s41598-024-80035-8                      ##
##                                                                           ##
##   Para adaptar para seu projeto, basta substituir:                        ##
##   - Os shapefiles pelo seu país/região de interesse                       ##
##   - As AOIs pelos seus polígonos de estudo                                ##
##   - Os nomes e rótulos conforme necessário                                ##
##                                                                           ##
###############################################################################



# =============================================================================
# BLOCO 0 — PACOTES NECESSÁRIOS
# =============================================================================
# Antes de rodar qualquer coisa, você precisa instalar e carregar os pacotes.
# Se for a primeira vez, descomente as linhas install.packages() abaixo e rode.
# Depois que instalar uma vez, não precisa instalar de novo — só carregar.


# --- Instalação (faça apenas uma vez) ----------------------------------------
# install.packages("ggplot2")
# install.packages("sf")
# install.packages("ggspatial")
# install.packages("ggpattern")
# install.packages("cowplot")
# install.packages("dplyr")

# NOTA: o pacote 'ggsn' foi desativado do CRAN. Usamos 'ggspatial' no lugar,
# que oferece as mesmas funções de barra de escala e rosa dos ventos,
# sendo mais moderno e estável.


# --- Carregamento (faça sempre que abrir o R/RStudio) ------------------------

library(ggplot2)
# ggplot2: o pacote mais famoso para visualização de dados no R.
# Trabalha com "camadas" — você vai adicionando elementos ao gráfico
# um por um (polígonos, pontos, texto, escala, etc.).

library(sf)
# sf = "Simple Features". É o padrão moderno para lidar com dados espaciais no R.
# Lê shapefiles (.shp), GeoJSON, e outros formatos. Substitui o antigo 'sp'.
# Todo objeto lido com st_read() vira um data.frame especial com uma coluna
# chamada 'geometry' que guarda as formas geográficas.

library(ggspatial)
# Permite adicionar elementos cartográficos ao ggplot:
# - Rosa dos ventos (annotation_north_arrow)
# - Barra de escala (annotation_scale)
# É mais simples e atual do que o ggsn.

library(ggpattern)
# Permite preencher polígonos com padrões (listras, pontos, xadrez...).
# Útil para representar áreas especiais sem usar cor sólida
# — por exemplo, territórios contestados ou zonas de exclusão.

library(cowplot)
# Facilita a combinação de múltiplos gráficos ggplot em uma única figura.
# Aqui é usado para encaixar o mapa inset (mini-mapa de localização)
# sobre o mapa principal.

library(dplyr)
# Pacote para manipulação de dados (filtrar, selecionar, renomear colunas...).
# Aqui usamos apenas a função filter() para remover algumas linhas.



# =============================================================================
# BLOCO 1 — CONFIGURAÇÕES INICIAIS
# =============================================================================

# Definir o diretório de trabalho
# ---------------------------------------------------------------------------
# setwd() diz ao R onde ficam seus arquivos. Tudo que você usar com caminho
# relativa (ex: "GIS/arquivo.shp") será buscado a partir desta pasta.
#
# IMPORTANTE: adapte o caminho abaixo para o seu computador!
# No Windows, use barras invertidas duplas: "C:\\Users\\Voce\\Projeto"
# No Mac/Linux, use barras normais: "/Users/Voce/Projeto"

setwd("~/Desktop/Tutorial_mapa/Ukraine_paper/")
# ^^ MUDE ISSO para o caminho da sua pasta de projeto ^^



# =============================================================================
# BLOCO 2 — IMPORTAR DADOS ESPACIAIS
# =============================================================================
# Shapefiles são o formato mais comum para dados vetoriais em SIG (GIS).
# Um shapefile na verdade é um conjunto de arquivos com o mesmo nome mas
# extensões diferentes (.shp, .dbf, .prj, .shx).
# A função st_read() lê tudo automaticamente quando você aponta para o .shp



# -----------------------------------------------------------------------------
# 2.1) Limites administrativos de nível 1 (estados/províncias/oblasts)
# -----------------------------------------------------------------------------
# Fonte dos dados: https://data.humdata.org/dataset/cod-ab-ukr
# Para outros países: https://gadm.org/ é uma ótima fonte gratuita

adm1 <- st_read("GIS/Administrative_divisions/Ukraine/Adm_1/ukr_admbnda_adm1_sspe_20220114.shp")
# st_read() lê o shapefile e cria um objeto do tipo "sf" (Simple Features).
# O resultado é parecido com uma tabela Excel, mas com uma coluna extra
# chamada "geometry" que contém as formas dos polígonos.

head(adm1)
# Veja as primeiras linhas para entender quais colunas existem.
# Procure colunas com nomes como ADM1_EN (nome em inglês), PCODE, etc.

plot(adm1["geometry"], axes = TRUE, graticule = st_crs(adm1))
# Plotagem rápida e simples para conferir se o shapefile foi lido corretamente.
# axes = TRUE: mostra as coordenadas nos eixos.
# graticule: desenha as linhas de latitude/longitude.
# NÃO é o mapa final — é só uma verificação rápida!



# --- Extrair a capital (Kyiv) para destacá-la no mapa ----------------------
capital <- subset(adm1, ADM1_EN == "Kyivska City")
# subset() filtra linhas de um data.frame com base em uma condição.
# Aqui pegamos apenas a linha onde o nome do oblast é "Kyivska City".
# DICA: troque "Kyivska City" pelo nome da sua região/cidade de interesse,
#        conforme aparece na coluna do seu shapefile.

capital <- st_centroid(capital$geometry)
# st_centroid() calcula o ponto central de um polígono.
# Isso serve para marcar a capital com um símbolo no centro do polígono.
# O resultado é um ponto (objeto POINT) com as coordenadas do centro.



# --- Separar territórios com status especial --------------------------------
# Aqui dividimos a Ucrânia em duas partes:
# 1) Território principal (sem Crimeia)
# 2) Crimeia e Sevastopol (serão plotados com textura diferente)

ukrsub1 <- subset(adm1, !ADM1_EN %in% c("Avtonomna Respublika Krym", "Sevastopilska"))
# O operador ! significa "NÃO". Então: pegue tudo que NÃO esteja nessa lista.
# %in% verifica se o valor está dentro de um vetor de opções.
# Resultado: Ucrânia sem Crimeia.

ukr1sub_b <- subset(adm1, ADM1_EN %in% c("Avtonomna Respublika Krym", "Sevastopilska"))
# Aqui SEM o !, então: pegue APENAS o que está nessa lista.
# Resultado: apenas Crimeia e Sevastopol.



# --- Calcular centróides dos oblasts para posicionar os rótulos de texto ----
adm1_coords <- st_centroid(adm1$geometry) %>%
               st_coordinates() %>%
               data.frame()
# Linha por linha:
# st_centroid(adm1$geometry) → calcula o ponto central de cada polígono
# st_coordinates()            → extrai as coordenadas X e Y como números
# data.frame()                → transforma em tabela com colunas X e Y
# O resultado é uma tabela onde cada linha é um oblast, com sua longitude (X)
# e latitude (Y) centrais.

adm1_coords$oblast <- adm1$ADM1_EN
# Adiciona uma nova coluna "oblast" ao data.frame com os nomes dos oblasts.
# Isso é necessário porque st_coordinates() não mantém os nomes automaticamente.
# DICA: no seu projeto, troque ADM1_EN pelo nome da coluna com os rótulos
#        que você quer exibir no mapa.



# --- Renomear os oblasts de ucraniano para inglês ---------------------------
# Os nomes no shapefile estão em transliteração ucraniana (ex: "Sumska").
# Vamos traduzir para inglês para publicação científica.
# DICA: se você não precisa renomear, pode pular todo este bloco.

adm1_coords$oblast <- as.factor(adm1_coords$oblast)
# Transforma a coluna em "fator" (tipo categórico do R).
# Isso permite alterar os NÍVEIS do fator, que é mais seguro do que
# alterar valores diretamente em uma coluna de texto.

# Agora renomeamos cada nível individualmente:
# Sintaxe: levels(coluna)[levels(coluna) == "nome_antigo"] = "nome_novo"

levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Avtonomna Respublika Krym"] = "Crimea"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Cherkaska"]       = "Cherkasy"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Chernihivska"]    = "Chernihiv"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Chernivetska"]    = "Chernivtsi"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Dnipropetrovska"] = "Dnipropetrovsk"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Donetska"]        = "Donetsk"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Ivano-Frankivska"]= "Ivano-Frankivsk"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Kharkivska"]      = "Kharkiv"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Khersonska"]      = "Kherson"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Khmelnytska"]     = "Khmelnytskyi"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Kirovohradska"]   = "Kirovohrad"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Kyivska"]         = "Kiev"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Kyivska City"]    = "Kiev City"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Luhanska"]        = "Luhansk"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Lvivska"]         = "Lviv"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Mykolaivska"]     = "Mykolaiv"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Odeska"]          = "Odessa"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Poltavska"]       = "Poltava"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Rivnenska"]       = "Rivne"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Sevastopilska"]   = "Sevastopol"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Sumska"]          = "Sumy"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Ternopilska"]     = "Ternopil"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Vinnytska"]       = "Vinnytsia"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Volynska"]        = "Volyn"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Zakarpatska"]     = "Zakarpattia"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Zaporizka"]       = "Zaporizhia"
levels(adm1_coords$oblast)[levels(adm1_coords$oblast) == "Zhytomyrska"]     = "Zhytomyr"



# -----------------------------------------------------------------------------
# 2.2) Limites administrativos de nível 2 (municípios/raions)
# -----------------------------------------------------------------------------
# Nível 2 são subdivisões dentro dos estados. Servem para dar detalhe interno
# ao mapa — as linhas internas dos municípios — sem precisar adicionar rótulos.

adm2 <- st_read("GIS/Administrative_divisions/Ukraine/Adm_2/ukr_admbnda_adm2_sspe_20220114.shp")
plot(adm2["geometry"], axes = TRUE, graticule = st_crs(adm2))
# Novamente, plot() é só para conferir. Os limites de nível 2 serão plotados
# com cor bem clara para aparecer apenas sutilmente no mapa.

ukrsub2 <- subset(adm2, !ADM1_EN %in% c("Avtonomna Respublika Krym", "Sevastopilska"))
# Mesma lógica de antes: removemos Crimeia do nível 2 também,
# para não entrar em conflito com a textura especial que usaremos lá.



# -----------------------------------------------------------------------------
# 2.3) Limites mundiais (países vizinhos)
# -----------------------------------------------------------------------------
# Fonte: https://public.opendatasoft.com/explore/dataset/world-administrative-boundaries/export/
# Alternativa mais fácil (menor resolução, não precisa de arquivo):
# wrld <- st_as_sf(maps::map("world", fill = TRUE, plot = FALSE))

world <- st_read("GIS/Administrative_divisions/World/world-administrative-boundaries.shp")
# Este shapefile contém as fronteiras de TODOS os países do mundo.
# Vamos filtrar apenas os vizinhos da Ucrânia para usar como contexto.

ctry <- world[world$name %in% c("Belarus", "Russian Federation",
                                 "Hungary", "Romania", "Slovakia",
                                 "Poland", "Moldova, Republic of"), ]
# Filtragem direta por indexação: world[condição, ] retorna apenas as linhas
# onde a condição é verdadeira. É equivalente a usar subset().
# DICA: verifique como os nomes dos países aparecem no seu shapefile mundial.
#        Às vezes "Russia" está como "Russian Federation", "Brazil" como "Brasil", etc.
#        Use unique(world$name) para listar todos os nomes disponíveis.

ctry$name[3:4] <- c("Moldova", "Russia")
# Renomeando dois países para nomes mais curtos.
# ctry$name[3:4] acessa as linhas 3 e 4 da coluna "name" do objeto ctry.
# ATENÇÃO: a ordem pode variar dependendo do seu shapefile!
# Verifique com: ctry$name (sem índice) para ver a ordem real antes de usar.


# --- Calcular centróides dos países para posicionar os rótulos --------------
ctry_coords <- as.data.frame(st_coordinates(st_centroid(ctry$geometry)))
# Mesmo processo dos oblasts:
# st_centroid() → ponto central de cada país
# st_coordinates() → extrai X e Y como números
# as.data.frame() → converte para tabela

ctry_coords$country <- ctry$name
# Adiciona os nomes dos países à tabela de coordenadas.



# -----------------------------------------------------------------------------
# 2.4) Áreas de Interesse (AOI — Areas of Interest)
# -----------------------------------------------------------------------------
# AOIs são polígonos que representam suas áreas de estudo específicas.
# Neste exemplo, há vários shapefiles separados (um por área), então
# importamos todos de uma vez usando um loop.

# Se você tiver apenas um shapefile de AOI, use simplesmente:
# aoi <- st_read("caminho/para/seu/aoi.shp")

# Se você tiver múltiplos arquivos, use o método abaixo:

files <- list.files(
  path      = "GIS/SatelliteImage/Img_AOI/",  # pasta onde estão os .shp
  recursive = TRUE,                             # busca também em subpastas
  full.names = TRUE,                            # retorna o caminho completo
  pattern   = "\\.shp$"                         # filtra apenas arquivos .shp
)
# list.files() retorna um vetor de caminhos de arquivo.
# O argumento pattern usa "expressão regular":
# "\\.shp$" significa: arquivo que termina (.shp no final = $) com .shp
# (o \\ é necessário porque . em regex significa "qualquer caractere")


# Importar todos os shapefiles em uma lista
aoi <- list()
# Criamos uma lista vazia para armazenar cada shapefile importado.
# list() é como uma "caixa" que pode guardar objetos de tipos diferentes.

for (i in seq_along(files)) {
  aoi[[i]] <- st_read(files[i])
  # st_read(files[i]): lê o i-ésimo arquivo e armazena na posição [[i]] da lista.
  
  names(aoi)[[i]] <- basename(dirname(files))[i]
  # Nomeia cada elemento da lista com o nome da pasta que contém o arquivo.
  # dirname() → pega apenas o caminho da pasta (remove o nome do arquivo)
  # basename() → pega apenas o nome final do caminho (sem barras)
  # Ex: "GIS/SatelliteImage/Img_AOI/oblast_kyiv/area1.shp"
  #       dirname → "GIS/SatelliteImage/Img_AOI/oblast_kyiv"
  #       basename → "oblast_kyiv"
}


# Combinar todos os shapefiles em um único objeto sf
aoi <- do.call(what = sf:::rbind.sf, args = aoi)
# do.call() aplica uma função usando uma lista como argumentos.
# sf:::rbind.sf é a versão do rbind() (empilhar linhas) para objetos sf.
# O resultado é um único shapefile com todos os polígonos AOI juntos.
# DICA: para isso funcionar, todos os shapefiles precisam ter o mesmo CRS
#        (sistema de coordenadas). Se não tiverem, use st_transform() antes.

aoi$id <- rownames(aoi)
# Adiciona uma coluna "id" com o número de cada linha (1, 2, 3...).
# Útil para identificar cada AOI individualmente se precisar depois.


# Visualização rápida para conferir
plot(st_geometry(adm1))
# st_geometry() extrai apenas as formas (sem os atributos da tabela).
# Isso plota apenas os contornos da Ucrânia.

plot(st_geometry(aoi), col = "darkorange", add = TRUE)
# add = TRUE: adiciona ao gráfico existente em vez de criar um novo.
# Assim vemos as AOIs sobrepostas ao mapa da Ucrânia.


# Calcular centróides das AOIs
sf_use_s2(FALSE)
# IMPORTANTE: s2 é a biblioteca de geometria esférica que o sf usa por padrão.
# Para algumas operações (como st_centroid em polígonos pequenos ou
# com geometrias inválidas), ela pode gerar erros. Desativamos com FALSE.
# Se o seu R não reclamar, pode deixar esse linha fora.

aoi_coords <- st_centroid(aoi)
# Calcula o centróide de cada polígono AOI.
# Poderia ser usado para marcar as AOIs com símbolos em vez de polígonos.
# Por ora está sendo calculado mas não usado diretamente no mapa.



# =============================================================================
# BLOCO 3 — PREPARAR A ÁREA DE PLOTAGEM (BOUNDING BOX)
# =============================================================================
# A "bounding box" (caixa delimitadora) define os limites do mapa:
# quanto de longitude (X) e latitude (Y) vai aparecer na janela final.
# Por padrão o ggplot ajusta ao seu dado principal, mas podemos expandir
# para mostrar contexto ao redor (países vizinhos, mar, etc.).

bbox_new <- st_bbox(adm1)
# st_bbox() retorna os 4 limites extremos do shapefile:
# xmin (oeste), ymin (sul), xmax (leste), ymax (norte)
# Resultado exemplo: xmin=22.1, ymin=44.4, xmax=40.2, ymax=52.4

xrange <- bbox_new$xmax - bbox_new$xmin
# Calcula a "largura" do mapa em graus de longitude.

yrange <- bbox_new$ymax - bbox_new$ymin
# Calcula a "altura" do mapa em graus de latitude.

# Agora expandimos cada lado por uma fração do intervalo total:
bbox_new[1] <- bbox_new[1] - (0.15 * xrange)  # xmin: expande 15% para a esquerda
bbox_new[3] <- bbox_new[3] + (0.20 * xrange)  # xmax: expande 20% para a direita
bbox_new[2] <- bbox_new[2] - (0.15 * yrange)  # ymin: expande 15% para baixo
bbox_new[4] <- bbox_new[4] + (0.17 * yrange)  # ymax: expande 17% para cima
# DICA: brinque com esses percentuais para dar mais ou menos "respiro" ao mapa.
# 0.0 = sem expansão (mapa recortado exatamente nos seus dados)
# 0.3 = expansão generosa de 30%



# =============================================================================
# BLOCO 4 — DEFINIR O TEMA VISUAL DO MAPA
# =============================================================================
# O "tema" controla tudo que não é dado: cor de fundo, linhas de grade,
# tamanho do texto dos eixos, bordas, etc.
# Criar um objeto de tema separado deixa o código do mapa mais limpo.

main_theme <- theme(
  
  panel.grid.major = element_blank(),
  # Remove as linhas de grade principais (as horizontais e verticais ao fundo).
  # element_blank() = "não mostrar nada aqui"
  
  panel.grid.minor = element_blank(),
  # Remove as linhas de grade secundárias (mais finas, entre as principais).
  
  panel.background = element_rect(fill = "#e8f2fa"),
  # Define a cor de fundo do painel (área do mapa).
  # "#e8f2fa" é um azul bem claro — simula a cor do mar.
  # DICA: troque pela cor que quiser. Use "white" ou "#FFFFFF" para branco.
  # Para encontrar cores HEX: https://colorpicker.me/
  
  panel.border = element_rect(colour = "black", fill = NA, linewidth = 1),
  # Desenha uma borda preta ao redor do painel.
  # fill = NA: a borda é só o contorno, sem preencher por cima do mapa.
  # linewidth = 1: espessura da linha (em pontos).
  
  axis.title = element_blank(),
  # Remove os títulos dos eixos ("Longitude" e "Latitude").
  # Em mapas, geralmente não precisamos desses títulos.
  
  axis.text = element_text(size = 20)
  # Mantém os números de coordenadas nos eixos, com tamanho 20.
  # DICA: use size = 0 ou axis.text = element_blank() para removê-los também.
)



# =============================================================================
# BLOCO 5 — AJUSTES FINAIS NOS DADOS ANTES DE PLOTAR
# =============================================================================

# Remover os oblasts de Kiev da tabela de rótulos
# (serão tratados separadamente com annotate() para melhor posicionamento)
adm1_coords <- dplyr::filter(adm1_coords, !(oblast %in% c("Kiev", "Kiev City")))
# dplyr::filter() é como subset() mas do pacote dplyr.
# O :: indica que estamos usando a função filter() especificamente do dplyr
# (evita conflito com outras funções filter() de outros pacotes).
# A condição !(oblast %in% c(...)) significa: mantenha tudo EXCETO esses dois.



# =============================================================================
# BLOCO 6 — CONSTRUIR O MAPA PRINCIPAL
# =============================================================================
# O ggplot funciona em camadas, como uma pilha de transparências:
# - Camadas de baixo são desenhadas primeiro (ficam "atrás")
# - Camadas de cima ficam por cima das anteriores
# A ordem IMPORTA — coloque os polígonos antes dos pontos e textos!

ukr_map <- ggplot() +
# ggplot() inicia um gráfico vazio. As camadas são adicionadas com "+".
# Note que usamos ggplot() sem dados — cada geom_sf() terá seus próprios dados.


  # --- CAMADA 1: Países vizinhos (fundo contextual) -------------------------
  geom_sf(data = ctry, fill = "#F2F2F2", col = "gray80") +
  # geom_sf() é a função que plota objetos espaciais (polígonos, linhas, pontos).
  # data = ctry: qual shapefile usar nesta camada.
  # fill = "#F2F2F2": cor de preenchimento dos polígonos (cinza bem claro).
  # col = "gray80": cor do contorno dos polígonos.
  # DICA: col pode ser "gray80", "black", "#FFFFFF", "transparent", etc.


  # --- CAMADA 2: Municípios da Ucrânia — nível 2 (detalhe interno) ----------
  geom_sf(data = ukrsub2, col = "gray90", fill = "white") +
  # col = "gray90": linhas dos municípios muito claras (quase invisíveis).
  # fill = "white": interior dos municípios em branco.
  # Essa camada dá uma leve textura interna à Ucrânia.


  # --- CAMADA 3: Estados (oblasts) — nível 1 (fronteiras principais) --------
  geom_sf(data = ukrsub1, fill = "transparent", col = "gray70", lwd = 0.6) +
  # fill = "transparent": sem preenchimento — os municípios (camada 2) aparecem.
  # col = "gray70": contorno dos estados em cinza médio.
  # lwd = 0.6: largura da linha (line width) em mm.
  # DICA: lwd menor = linha mais fina e delicada; maior = linha grossa e marcada.


  # --- CAMADA 4: Crimeia e Sevastopol com textura de listras ----------------
  geom_sf_pattern(
    data            = ukr1sub_b,    # shapefile da Crimeia e Sevastopol
    pattern         = "stripe",     # tipo de padrão: listras
    fill            = "white",      # cor de fundo entre as listras
    col             = "gray70",     # cor da borda do polígono
    lwd             = 0.2,          # espessura da borda
    pattern_density = 0.2,          # densidade das listras (0 a 1; maior = mais listras)
    pattern_spacing = 0.01,         # espaçamento entre listras (em proporção do painel)
    pattern_colour  = "gray70"      # cor das próprias listras
  ) +
  # geom_sf_pattern() é do pacote ggpattern.
  # Útil para representar áreas sem atribuir uma cor sólida —
  # por exemplo: área de exclusão, dado ausente, território disputado.
  # Outros padrões disponíveis: "crosshatch", "circle", "wave", "weave", "magick"


  # --- CAMADA 5: Áreas de Interesse (AOI) ------------------------------------
  geom_sf(data = aoi, fill = "darkorange", col = "black", stroke = 1, alpha = 0.7) +
  # fill = "darkorange": polígonos em laranja para destaque visual.
  # col = "black": contorno preto.
  # stroke = 1: espessura do contorno.
  # alpha = 0.7: transparência (0 = invisível, 1 = totalmente opaco).
  #              Com 0.7 ficam levemente transparentes — bom para sobreposição.

  # Alternativa comentada: usar diamantes (shape = 23) nos centróides das AOIs
  # em vez de polígonos preenchidos — útil quando as AOIs são muito pequenas
  # geom_sf(data = aoi_coords, fill = "#ffa333", shape = 23, size = 2, col="black", stroke=.8) +


  # --- CAMADA 6: Símbolo da capital (Kyiv) -----------------------------------
  geom_sf(data = capital, shape = 13, size = 2, stroke = 1.5) +
  # shape = 13: símbolo de alvo/mira (círculo com cruz) — clássico para capitais.
  # Outros shapes úteis: 16 (círculo), 17 (triângulo), 18 (losango), 8 (asterisco)
  # Referência completa: execute ?pch no console do R ou busque "R pch shapes"
  # size = 2: tamanho do símbolo em mm.
  # stroke = 1.5: espessura das linhas do símbolo.


  # --- Definir os limites de visualização ------------------------------------
  coord_sf(
    xlim   = c(bbox_new[1], bbox_new[3]),  # limites de longitude (x): oeste a leste
    ylim   = c(bbox_new[2], bbox_new[4]),  # limites de latitude (y): sul a norte
    expand = FALSE                          # não adiciona margem automática extra
  ) +
  # coord_sf() define o "zoom" do mapa — o que fica dentro da janela de plotagem.
  # Usamos os valores da bbox_new expandida que calculamos no Bloco 3.
  # expand = FALSE: respeita exatamente os limites que definimos.


  # --- CAMADA 7: Rótulos dos oblasts ----------------------------------------
  geom_text(
    data  = adm1_coords,
    aes(x = X, y = Y, label = oblast),  # X, Y = coordenadas; label = texto a exibir
    size  = 4.5,                          # tamanho da fonte
    col   = "gray55"                      # cor do texto (cinza médio)
  ) +
  # geom_text() adiciona texto em posições específicas do gráfico.
  # aes() mapeia variáveis do data.frame aos atributos visuais.
  # DICA: use fontface = "italic" para itálico ou "bold" para negrito.
  #        Use family = "serif" para fonte com serifa.


  # --- CAMADA 8: Rótulo da capital -------------------------------------------
  annotate(
    geom      = "text",
    x         = st_coordinates(capital)[1] + 0.6,  # longitude do centróide + offset
    y         = st_coordinates(capital)[2] + 0.25, # latitude do centróide + offset
    label     = "Kyiv",
    fontface  = "bold",
    color     = "gray30",
    size      = 5
  ) +
  # annotate() adiciona elementos fixos ao gráfico (não dependem de um data.frame).
  # geom = "text": adiciona texto.
  # O +0.6 e +0.25 são ajustes manuais de posição para o rótulo não sobrepor
  # o símbolo da capital. Ajuste conforme necessário para seu mapa.


  # --- CAMADA 9: Rótulos dos países vizinhos --------------------------------
  # Cada annotate() abaixo adiciona o nome de um país.
  # Os offsets (+18, -0.5, etc.) ajustam manualmente a posição dos rótulos.
  # Como os centróides dos países grandes (Rússia, Polônia) podem ficar fora
  # da janela de visualização, é comum ajustar a posição manualmente.
  
  annotate(geom = "text",
           x = ctry_coords[1, 1], y = ctry_coords[1, 2],
           label = "ROMANIA", fontface = "bold", color = "gray75", size = 5) +
  
  annotate(geom = "text",
           x = ctry_coords[2, 1], y = ctry_coords[2, 2] - 0.5,
           label = "BELARUS", fontface = "bold", color = "gray75", size = 5) +
  
  annotate(geom = "text",
           x = ctry_coords[3, 1] + 0.05, y = ctry_coords[3, 2],
           label = "MOLDOVA", fontface = "bold", color = "gray75", size = 5) +
  
  annotate(geom = "text",
           x = ctry_coords[4, 1] + 18, y = ctry_coords[4, 2] - 0.5,
           label = "RUSSIA", fontface = "bold", color = "gray75", size = 5) +
  # NOTA: o centróide da Rússia fica muito à direita (leste da Rússia).
  # O +18 é um ajuste agressivo para trazer o rótulo para a área visível do mapa.
  # Isso é normal para países muito grandes — o centróide fica longe da área que
  # aparece no mapa. Uma alternativa mais elegante é usar coordenadas fixas:
  # x = 36.5, y = 51.0 (por exemplo).
  
  annotate(geom = "text",
           x = ctry_coords[5, 1] + 1.2, y = ctry_coords[5, 2],
           label = "HUNGARY", fontface = "bold", color = "gray75", size = 5) +
  
  annotate(geom = "text",
           x = ctry_coords[6, 1] + 2, y = ctry_coords[6, 2] - 0.5,
           label = "POLAND", fontface = "bold", color = "gray75", size = 5) +
  # ATENÇÃO: no script original, os índices de Russia e Poland estavam ambos
  # como [6, ]. Isso é um bug — cada país deve ter seu índice correto.
  # Verifique com: ctry_coords (sem índice) para ver a ordem dos seus países.
  
  annotate(geom = "text",
           x = ctry_coords[7, 1] + 1.5, y = ctry_coords[7, 2] + 0.15,
           label = "SLOVAKIA", fontface = "bold", color = "gray75", size = 5) +


  # --- CAMADA 10: Rótulo do Mar Negro ----------------------------------------
  annotate(
    geom     = "text",
    x        = 32,         # longitude fixa (valor manualmente escolhido)
    y        = 44.5,       # latitude fixa
    label    = "B l a c k   S e a",  # espaços extras criam efeito espaçado
    fontface = "italic",
    color    = "gray70",
    size     = 5,
    angle    = 310         # rotação em graus (0 = horizontal, 90 = vertical)
  ) +
  # Aqui usamos coordenadas fixas em vez de centróides porque o Mar Negro
  # é uma feição do FUNDO do mapa (cor do painel = "#e8f2fa") e não tem
  # um shapefile próprio. A posição foi escolhida visualmente.
  # DICA: angle = 310 inclina o texto levemente para a esquerda, seguindo
  #         a orientação aproximada da costa.


  # --- CAMADA 11: Rosa dos ventos e barra de escala (ggspatial) -------------
  # Estas funções do ggspatial são mais modernas que o ggsn original.
  
  annotation_north_arrow(
    location = "br",        # bottom-right (canto inferior direito)
    # Outras opções: "bl" (bottom-left), "tr" (top-right), "tl" (top-left)
    which_north = "true",   # "true" = norte geográfico; "grid" = norte do mapa
    style = north_arrow_fancy_orienteering(),
    # Estilos disponíveis:
    # north_arrow_orienteering() — seta clássica com N
    # north_arrow_fancy_orienteering() — versão mais estilizada
    # north_arrow_minimal() — seta simples sem ornamentos
    # north_arrow_nautical() — estilo náutico com 8 direções
    pad_x = unit(0.3, "cm"),  # distância horizontal da borda
    pad_y = unit(0.5, "cm")   # distância vertical da borda
  ) +
  
  annotation_scale(
    location   = "br",      # mesmo canto que a rosa
    width_hint = 0.25,      # proporção da largura do mapa (0.25 = 25%)
    # width_hint é uma sugestão — o ggspatial ajustará para um valor "limpo"
    # (ex: 100 km, 200 km, etc.)
    pad_x = unit(0.3, "cm"),
    pad_y = unit(1.2, "cm"),  # mais alto que a rosa para não sobrepor
    text_cex = 1.2            # tamanho do texto da escala
  ) +


  # --- Aplicar o tema criado no Bloco 4 ------------------------------------
  main_theme
# Tudo que definimos em main_theme é aplicado aqui.
# Isso controla grade, fundo, bordas e texto dos eixos.



# =============================================================================
# BLOCO 7 — CONSTRUIR O MAPA INSET (MINI-MAPA DE LOCALIZAÇÃO)
# =============================================================================
# O mapa inset é um pequeno mapa de contexto que mostra onde o mapa principal
# está localizado no mundo ou continente. É uma boa prática em publicações
# científicas, especialmente para regiões que podem não ser óbvias para
# leitores internacionais.

europe_map <- ggplot() +
  
  # Fundo: todos os países do mundo (será recortado para a Europa)
  geom_sf(data = world, col = "gray50", fill = "gray85") +
  
  # Retângulo vermelho mostrando a área do mapa principal
  geom_rect(
    aes(
      xmin = st_bbox(adm1)[[1]],  # limite oeste da Ucrânia
      ymin = st_bbox(adm1)[[2]],  # limite sul da Ucrânia
      xmax = st_bbox(adm1)[[3]],  # limite leste da Ucrânia
      ymax = st_bbox(adm1)[[4]]   # limite norte da Ucrânia
    ),
    fill   = NA,         # sem preenchimento (só o contorno)
    colour = "darkred",  # cor do contorno do retângulo
    size   = 0.8         # espessura do contorno
  ) +
  # geom_rect() desenha um retângulo definido por xmin, xmax, ymin, ymax.
  # Aqui usamos os limites exatos da Ucrânia para mostrar sua posição na Europa.
  # DICA: troque st_bbox(adm1) pelo bbox do seu shapefile de interesse.
  
  # Definir a janela de visualização (Europa)
  coord_sf(xlim = c(-25, 50), ylim = c(35, 70), expand = FALSE) +
  # Estes valores recortam o mapa mundial para mostrar apenas a Europa.
  # -25 a 50 = de Portugal (oeste) até o Cáspio (leste), em longitude
  #  35 a 70 = do norte da África até Escandinávia, em latitude
  # DICA: ajuste esses valores para focar na região relevante para seu inset.
  
  theme_minimal() +
  # theme_minimal() é um tema pré-definido do ggplot com fundo limpo.
  # Serve como ponto de partida — vamos sobrescrever algumas configurações abaixo.
  
  theme(
    panel.grid.major  = element_blank(),   # sem grade
    panel.grid.minor  = element_blank(),   # sem grade secundária
    panel.background  = element_rect(fill = "#FEFEFE"),  # fundo quase branco
    panel.border      = element_rect(colour = "black", fill = NA, size = 1),  # borda
    axis.title        = element_blank(),   # sem títulos de eixo
    axis.text         = element_blank(),   # sem números de coordenadas
    axis.ticks        = element_blank()    # sem marcações nos eixos
  )
# No inset, removemos texto e ticks dos eixos pois o mapa é pequeno
# e esses elementos seriam ilegíveis e poluiriam a visualização.



# =============================================================================
# BLOCO 8 — COMPOR O MAPA FINAL (MAPA PRINCIPAL + INSET)
# =============================================================================
# cowplot::ggdraw() cria uma "tela" em branco onde podemos posicionar
# múltiplos gráficos com coordenadas de 0 a 1 (proporção da tela).

ukr_map_final <- ggdraw() +
  
  draw_plot(ukr_map) +
  # draw_plot() sem x, y, width, height usa os padrões:
  # ocupa toda a tela (0,0) com width=1 e height=1.
  # Este é o mapa principal, então deve ocupar tudo.
  
  draw_plot(
    europe_map,
    x      = 0.792,  # posição horizontal do canto ESQUERDO do inset (0 a 1)
    y      = 0.772,  # posição vertical do canto INFERIOR do inset (0 a 1)
    width  = 0.20,   # largura do inset como fração da tela total
    height = 0.20    # altura do inset como fração da tela total
  )
# x=0.792 e y=0.772 posicionam o inset no canto superior direito.
# DICA para calcular a posição:
#   - x próximo de 1 → mais à direita
#   - y próximo de 1 → mais para cima
#   - Para o inset não sair da tela: x + width <= 1 e y + height <= 1
#   Exemplo: x=0.79, width=0.20 → o canto direito fica em 0.79+0.20=0.99 ✓
#
# DICA para redimensionar o inset:
#   - Aumente width e height para um inset maior (ex: 0.25, 0.25)
#   - Diminua para um inset menor (ex: 0.15, 0.15)
#   - Ajuste x e y para reposicionar conforme necessário



# =============================================================================
# BLOCO 9 — VISUALIZAR E SALVAR O MAPA
# =============================================================================

# Visualizar no RStudio antes de salvar
# ukr_map_final
# Descomente a linha acima para ver o resultado no painel "Plots" do RStudio.
# Isso é útil para ajustes antes de salvar o arquivo final.


# Definir o caminho e nome do arquivo de saída
OUTFILE <- "~/Downloads/map.jpg"
# DICA: troque "~/Downloads/" pelo diretório que preferir.
# Formatos suportados pelo ggsave: .jpg, .png, .pdf, .svg, .tiff, .eps
# Para publicação científica, prefira .pdf ou .tiff (melhor qualidade vetorial/alta resolução)
# Para uso digital (slides, web), .png é ótimo.


# Salvar o mapa
ggsave(
  filename = OUTFILE,
  plot     = ukr_map_final,  # qual objeto gráfico salvar
  width    = 25,             # largura em cm
  height   = 17,             # altura em cm
  units    = "cm",           # unidade (cm, in, mm, px)
  dpi      = 450,            # resolução em pontos por polegada
  bg       = "white"         # cor de fundo do arquivo (evita fundo transparente)
)
# dpi recomendado por uso:
# - Publicação científica: >= 300 dpi (Nature/Science pedem 300-600 dpi)
# - Apresentações/web: 150-200 dpi (arquivo menor)
# - Impressão de qualidade: 600 dpi
#
# width e height:
# - Para uma figura de coluna dupla (Nature): width ~17-18 cm
# - Para uma figura de página inteira: width ~20-25 cm
# - Para um poster: aumente proporcionalmente (ex: 50x35 cm)
#
# DICA FINAL: se o mapa salvo estiver cortando elementos nas bordas,
# aumente levemente width ou height até caber tudo.



###############################################################################
##                                                                           ##
##   RESUMO DA ORDEM DAS CAMADAS NO MAPA (de baixo para cima):              ##
##                                                                           ##
##   1. geom_sf(ctry)         → países vizinhos (fundo)                     ##
##   2. geom_sf(ukrsub2)      → municípios ucranianos (detalhe interno)     ##
##   3. geom_sf(ukrsub1)      → estados ucranianos (fronteiras principais)  ##
##   4. geom_sf_pattern(...)  → Crimeia com textura de listras              ##
##   5. geom_sf(aoi)          → áreas de interesse (em laranja)             ##
##   6. geom_sf(capital)      → símbolo da capital                          ##
##   7. geom_text(adm1_coords)→ nomes dos estados                           ##
##   8. annotate("text", ...) → nomes de cidades e países (sobrepostos)     ##
##   9. annotation_north_arrow→ rosa dos ventos                              ##
##  10. annotation_scale(...)  → barra de escala                            ##
##  11. main_theme             → estilo visual geral                        ##
##                                                                           ##
###############################################################################
