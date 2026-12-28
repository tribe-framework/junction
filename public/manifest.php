<?php
include_once("_init.php");
header("Content-Type: application/manifest+json");
?>
{
  "name": <?php echo json_encode($junction_name) ?>,
  "short_name": <?php echo json_encode($junction_name) ?>,
  "description": "Build your vision",
  "start_url": "/",
  "scope": "/",
  "display": "standalone",
  "background_color": "#FFF8F0",
  "theme_color": "#41B3FF",
  "prefer_related_applications": true,
  "icons": [
    {
      "src": "/favicon.png",
      "sizes": "512x512",
      "type": "image/png"
    }
  ]
}
