# Confecção mapa de Limoeiro do Norte - CE
#============================================#
#Baixando e rodando os pacotes
if (!require("pacman")) install.packages("pacman"); pacman::p_load(here, ggplot2, terra,
                                                                   sf, tidyverse, ggpattern, 
                                                                   cowplot, ggspatial, patchwork)
#============================================#
##Dados baixados de: https://data.humdata.org/dataset/cod-ab-bra
##Dados baixados de: https://geoftp.ibge.gov.br/organizacao_do_territorio/malhas_territoriais/malhas_de_setores_censitarios__divisoes_intramunicipais/censo_2022_preliminar/setores/shp/UF/CE/
#============================================#
 # 1- Baixando o Brasil (adm1)
br <- st_read(here("Dados","geoBoundaries-BRA-ADM1.geojson"))
#============================================#
 # 2- Baixando estados (adm2)
cidades <- st_read(here("Dados","geoBoundaries-BRA-ADM2.geojson"))
plot(br["geometry"], axes = TRUE, graticule = st_crs(ce))
#============================================# 
 # 3-  Selecionando o Ceará
ce <- br %>%
  filter(shapeName %in% c("Ceara"))
plot(ce["geometry"], axes = TRUE, graticule = st_crs(ce))
#============================================#
 # 4- Selecionando Limoeiro Do Norte!
ln <- cidades %>% 
  filter(shapeName %in% c("Limoeiro do Norte"))
plot(ln["geometry"], axes = TRUE, graticule = st_crs(ln))
#============================================#
 # 5- Bairros de Limoeiro
bairros_ce <- st_read(here("Dados","CE_Malha_Preliminar_2022"))
bairros_ln <- bairros_ln%>% 
  filter(NM_MUN %in% c("Limoeiro do Norte"))
plot(bairros_ln["geometry"], axes = TRUE, graticule = st_crs(bairros_ln))
#============================================#
 # 6- Mapa de Limoeiro
Map_bairros_ln <- ggplot() +
  geom_sf(data = bairros_ln, fill = "lightblue", color = "black", linewidth = 0.8) +
  theme_minimal_grid()
# ============================================#
# 7. Mapa Inset: Ceará -> Limoeiro
# ============================================#
mapa_inset <- ggplot() +
  # Plota o estado do Ceará como contexto de fundo
  geom_sf(data = ce, fill = "lightgray", color = "black", linewidth = 0.8) +
  # Sobrepõe o polígono da bounding box de Limoeiro do Norte em vermelho
  geom_sf(data = ln, fill = "darkblue", color = "darkblue", linewidth = 1) +
  theme_void() 

plot(mapa_inset)
#============================================#
library(patchwork)

# A sobreposição final
mapa_final <- Map_bairros_ln + 
  patchwork::inset_element(
    p = mapa_inset,   # O objeto que vai ser injetado
    left   = 0.65,    # Ponto X inicial (começa aos 65% da largura da tela)
    bottom = 0.65,    # Ponto Y inicial (começa aos 65% da altura da tela)
    right  = 0.98,    # Ponto X final (vai até quase encostar na margem direita: 98%)
    top    = 0.98     # Ponto Y final (vai até quase encostar no topo: 98%)
  )

print(mapa_final)



# Coloca o mapa do Ceará (p2) no canto do mapa de Limoeiro (p1)
bairros_ln + inset_element(mapa_inset, left = 0.6, bottom = 0.6, right = 1, top = 1)
