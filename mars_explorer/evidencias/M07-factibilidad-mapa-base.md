# F08 / AC13 — investigación preliminar, sin implementación

Informe de solo lectura de Planetary Data (`opencode-go/deepseek-v4-pro`) mientras el PR #3 seguía pendiente de integración. El especialista reportó consultar los configs MMGIS para M20 y MSL y las capacidades WMTS de Mars Trek para los siguientes mosaicos:

- [Jezero HiRISE](https://trek.nasa.gov/tiles/Mars/EQ/JEZ_hirise_soc_006_orthoMosaic_25cm_Eqc_latTs0_lon0_first_dd/1.0.0/WMTSCapabilities.xml)
- [Jezero CTX](https://trek.nasa.gov/tiles/Mars/EQ/JEZ_ctx_B_soc_008_orthoMosaic_6m_Eqc_latTs0_lon0/1.0.0/WMTSCapabilities.xml)
- [Gale CTX](https://trek.nasa.gov/tiles/Mars/EQ/Gale_CTX_BlockAdj_dd/1.0.0/WMTSCapabilities.xml)

La ficha del especialista reporta metadatos de ejes, extensión y matriz de teselas en WMTS más explícitos que los del endpoint de configuración MMGIS. No se descargaron ni registraron teselas en la app. Un mosaico en coordenadas angulares con escala longitudinal uniforme no debe estirarse por inspección visual para ajustarlo al visor local, que usa `cos(φ₀)` en x. Antes de aceptar F08, verificar el CRS de cada fuente y aplicar su transformación explícita; comparar varios puntos de control contra una tolerancia fijada por resolución y medir el peso real del recorte offline.

La [política general de JPL](https://www.jpl.nasa.gov/jpl-image-use-policy/) no verifica por sí sola los derechos o créditos de cada mosaico o producto derivado. No se confirmó una autorización de redistribución, un tamaño medido, ni el error residual exigido por AC13. **Decisión recomendada: conservar la retícula esquemática etiquetada; F08 sigue sin implementar.**
