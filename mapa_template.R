# ==============================================================================
#  TEMPLATE — MAPAS CIENTÍFICOS NO R
#  Substitua os blocos marcados com << >> pelos seus dados
# ==============================================================================


# ------------------------------------------------------------------------------
# 0. PACOTES
# ------------------------------------------------------------------------------
# install.packages(c("ggplot2","sf","ggspatial","ggpattern","cowplot","dplyr"))

library(ggplot2)    # visualização em camadas
library(sf)         # leitura e manipulação de dados espaciais
library(ggspatial)  # rosa dos ventos e barra de escala
library(ggpattern)  # preenchimento com texturas/padrões
library(cowplot)    # composição de múltiplos mapas (inset)
library(dplyr)      # manipulação de tabelas


# ------------------------------------------------------------------------------
# 1. DIRETÓRIO DE TRABALHO
# ------------------------------------------------------------------------------
setwd("<<CAMINHO/DA/SUA/PASTA>>")


# ------------------------------------------------------------------------------
# 2. IMPORTAR SHAPEFILES
# ------------------------------------------------------------------------------

# Nível 1 — estados / províncias / regiões principais
adm1 <- st_read("<<caminho/adm1.shp>>")

# Nível 2 — municípios / subdivisões internas (opcional, melhora o detalhe)
adm2 <- st_read("<<caminho/adm2.shp>>")

# Contexto mundial (países vizinhos / entorno)
world <- st_read("<<caminho/world.shp>>")
# Alternativa sem arquivo local (resolução menor):
# world <- st_as_sf(maps::map("world", fill = TRUE, plot = FALSE))

# Área de interesse — AOI (seus polígonos de estudo)
# Opção A: um único shapefile
aoi <- st_read("<<caminho/aoi.shp>>")

# Opção B: múltiplos shapefiles numa pasta — empilha tudo em um só objeto
# files <- list.files("<<pasta/aoi>>", recursive = TRUE,
#                     full.names = TRUE, pattern = "\\.shp$")
# aoi <- do.call(sf:::rbind.sf, lapply(files, st_read))


# ------------------------------------------------------------------------------
# 3. SUBSETS E CASOS ESPECIAIS (adapte ou remova conforme necessário)
# ------------------------------------------------------------------------------

# Região principal (excluindo área especial, se houver)
adm1_main <- subset(adm1, !<<COLUNA_NOME>> %in% c("<<REGIAO_EXCLUIDA>>"))

# Área especial — será plotada com textura diferenciada
adm1_special <- subset(adm1,  <<COLUNA_NOME>> %in% c("<<REGIAO_ESPECIAL>>"))

# ADM-2 alinhado ao mesmo subset
adm2_main <- subset(adm2, !<<COLUNA_NOME>> %in% c("<<REGIAO_EXCLUIDA>>"))

# Países vizinhos de interesse
neighbors <- world[world$name %in% c("<<PAIS_1>>", "<<PAIS_2>>", "<<PAIS_3>>"), ]

# Ponto da capital / cidade de destaque
capital <- st_centroid(
  subset(adm1, <<COLUNA_NOME>> == "<<NOME_CAPITAL>>")$geometry
)


# ------------------------------------------------------------------------------
# 4. COORDENADAS DE CENTRÓIDES — para posicionar rótulos de texto
# ------------------------------------------------------------------------------

# Centróides das regiões (ADM-1)
adm1_coords <- st_centroid(adm1$geometry) |>
               st_coordinates() |>
               as.data.frame()
adm1_coords$label <- adm1$<<COLUNA_NOME>>   # coluna com os nomes a exibir

# Centróides dos países vizinhos
neighbors_coords <- st_centroid(neighbors$geometry) |>
                    st_coordinates() |>
                    as.data.frame()
neighbors_coords$label <- neighbors$name

# Centróides das AOIs (caso precise marcar com símbolo no lugar de polígono)
sf_use_s2(FALSE)   # desativa geometria esférica para evitar erros em polígonos pequenos
aoi_coords <- st_centroid(aoi)

# Remover rótulos que serão anotados manualmente (evita sobreposição)
adm1_coords <- filter(adm1_coords, !label %in% c("<<REGIAO_SEM_ROTULO_1>>",
                                                   "<<REGIAO_SEM_ROTULO_2>>"))


# ------------------------------------------------------------------------------
# 5. BOUNDING BOX — define e expande a área de visualização
# ------------------------------------------------------------------------------
bbox <- st_bbox(adm1)

x_range <- bbox$xmax - bbox$xmin
y_range <- bbox$ymax - bbox$ymin

bbox["xmin"] <- bbox["xmin"] - (0.15 * x_range)  # margem esquerda
bbox["xmax"] <- bbox["xmax"] + (0.20 * x_range)  # margem direita
bbox["ymin"] <- bbox["ymin"] - (0.15 * y_range)  # margem inferior
bbox["ymax"] <- bbox["ymax"] + (0.17 * y_range)  # margem superior
# Ajuste os percentuais (0.15, 0.20...) para dar mais ou menos respiro ao mapa


# ------------------------------------------------------------------------------
# 6. TEMA VISUAL
# ------------------------------------------------------------------------------
map_theme <- theme(
  panel.grid.major  = element_blank(),
  panel.grid.minor  = element_blank(),
  panel.background  = element_rect(fill = "<<COR_DE_FUNDO>>"),
  # Sugestões: "#e8f2fa" (azul mar), "white", "#f5f5f0" (bege claro)
  panel.border      = element_rect(colour = "black", fill = NA, linewidth = 1),
  axis.title        = element_blank(),
  axis.text         = element_text(size = <<TAMANHO_TEXTO_EIXO>>)
  # Para remover os textos dos eixos: axis.text = element_blank()
)


# ------------------------------------------------------------------------------
# 7. MAPA PRINCIPAL
# ------------------------------------------------------------------------------
main_map <- ggplot() +

  # Camada 1 — contexto: países / entorno
  geom_sf(data = neighbors, fill = "#F2F2F2", col = "gray80") +

  # Camada 2 — subdivisões internas (ADM-2), linha bem clara
  geom_sf(data = adm2_main, col = "gray90", fill = "white") +

  # Camada 3 — regiões principais (ADM-1)
  geom_sf(data = adm1_main, fill = "transparent", col = "gray70", lwd = 0.6) +

  # Camada 4 — área especial com textura (remova se não precisar)
  geom_sf_pattern(data = adm1_special,
                  pattern         = "stripe",   # "stripe","crosshatch","circle","wave"
                  fill            = "white",
                  col             = "gray70",
                  lwd             = 0.2,
                  pattern_density = 0.2,
                  pattern_spacing = 0.01,
                  pattern_colour  = "gray70") +

  # Camada 5 — áreas de interesse (AOI)
  geom_sf(data = aoi, fill = "<<COR_AOI>>", col = "black",
          stroke = 1, alpha = 0.7) +
  # Sugestões de cor: "darkorange", "#E63946", "#2A9D8F"
  # Para usar símbolo no centróide em vez de polígono:
  # geom_sf(data = aoi_coords, shape = 23, fill = "darkorange",
  #         col = "black", size = 2, stroke = 0.8)

  # Camada 6 — ponto da capital
  geom_sf(data = capital, shape = 13, size = 2, stroke = 1.5) +
  # shape: 13=alvo, 16=círculo, 17=triângulo, 18=losango, 8=asterisco

  # Limites de visualização
  coord_sf(xlim   = c(bbox["xmin"], bbox["xmax"]),
           ylim   = c(bbox["ymin"], bbox["ymax"]),
           expand = FALSE) +

  # Rótulos das regiões (ADM-1)
  geom_text(data = adm1_coords,
            aes(x = X, y = Y, label = label),
            size = <<TAMANHO_ROTULO_REGIOES>>, col = "gray55") +

  # Rótulo da capital — posição ajustada manualmente com offset
  annotate("text",
           x        = st_coordinates(capital)[1] + <<OFFSET_X>>,
           y        = st_coordinates(capital)[2] + <<OFFSET_Y>>,
           label    = "<<NOME_CAPITAL>>",
           fontface = "bold", color = "gray30",
           size     = <<TAMANHO_ROTULO_CAPITAL>>) +

  # Rótulos dos países vizinhos — repita o bloco abaixo para cada país
  annotate("text",
           x        = neighbors_coords[<<INDICE>>, 1] + <<OFFSET_X>>,
           y        = neighbors_coords[<<INDICE>>, 2] + <<OFFSET_Y>>,
           label    = "<<NOME_PAIS>>",
           fontface = "bold", color = "gray75",
           size     = <<TAMANHO_ROTULO_PAIS>>) +

  # Rótulo de feição hídrica (mar, lago, rio) — coordenadas fixas manuais
  annotate("text",
           x        = <<LONGITUDE_FIXO>>,
           y        = <<LATITUDE_FIXO>>,
           label    = "<<NOME_CORPO_DAGUA>>",
           fontface = "italic", color = "gray70",
           size     = <<TAMANHO>>, angle = <<ANGULO>>) +

  # Rosa dos ventos
  annotation_north_arrow(
    location    = "br",   # "br","bl","tr","tl"
    which_north = "true",
    style       = north_arrow_fancy_orienteering(),
    # Estilos: north_arrow_minimal(), north_arrow_orienteering(), north_arrow_nautical()
    pad_x = unit(0.3, "cm"),
    pad_y = unit(0.5, "cm")
  ) +

  # Barra de escala
  annotation_scale(
    location   = "br",
    width_hint = 0.25,    # ~25% da largura do mapa
    pad_x      = unit(0.3, "cm"),
    pad_y      = unit(1.2, "cm"),
    text_cex   = 1.2
  ) +

  map_theme


# ------------------------------------------------------------------------------
# 8. MAPA INSET (mini-mapa de localização)
# ------------------------------------------------------------------------------
inset_map <- ggplot() +

  geom_sf(data = world, col = "gray50", fill = "gray85") +

  # Retângulo destacando a área do mapa principal
  geom_rect(aes(xmin = st_bbox(adm1)[[1]], ymin = st_bbox(adm1)[[2]],
                xmax = st_bbox(adm1)[[3]], ymax = st_bbox(adm1)[[4]]),
            fill = NA, colour = "darkred", linewidth = 0.8) +

  # Janela do inset — ajuste para o continente/região relevante
  coord_sf(xlim = c(<<INSET_XMIN>>, <<INSET_XMAX>>),
           ylim = c(<<INSET_YMIN>>, <<INSET_YMAX>>),
           expand = FALSE) +
  # Exemplo Europa: xlim = c(-25, 50), ylim = c(35, 70)
  # Exemplo América do Sul: xlim = c(-82, -34), ylim = c(-56, 13)

  theme_minimal() +
  theme(panel.grid  = element_blank(),
        panel.background = element_rect(fill = "#FEFEFE"),
        panel.border     = element_rect(colour = "black", fill = NA, linewidth = 1),
        axis.title  = element_blank(),
        axis.text   = element_blank(),
        axis.ticks  = element_blank())


# ------------------------------------------------------------------------------
# 9. COMPOSIÇÃO FINAL (mapa principal + inset)
# ------------------------------------------------------------------------------
final_map <- ggdraw() +
  draw_plot(main_map) +
  draw_plot(inset_map,
            x      = <<INSET_POS_X>>,   # posição horizontal (0–1); ~0.79 = direita
            y      = <<INSET_POS_Y>>,   # posição vertical   (0–1); ~0.77 = cima
            width  = <<INSET_LARGURA>>, # ex: 0.20 = 20% da tela
            height = <<INSET_ALTURA>>)  # ex: 0.20 = 20% da tela
# Regra: INSET_POS_X + INSET_LARGURA <= 1  (não sair da tela)
#        INSET_POS_Y + INSET_ALTURA   <= 1


# ------------------------------------------------------------------------------
# 10. SALVAR
# ------------------------------------------------------------------------------
ggsave(
  filename = "<<CAMINHO/SAIDA/mapa.jpg>>",
  plot     = final_map,
  width    = <<LARGURA_CM>>,   # ex: 25
  height   = <<ALTURA_CM>>,    # ex: 17
  units    = "cm",
  dpi      = 450,              # >= 300 para publicação científica
  bg       = "white"
)
# Formatos: .jpg .png .pdf .svg .tiff
# Para vetorial (publicação): .pdf ou .svg
# Para digital/slides: .png
