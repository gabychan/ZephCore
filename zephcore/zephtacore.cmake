# SPDX-License-Identifier: MIT
# ZephtaCore build additions, included from CMakeLists.txt via the # ZTC: seam.

if(CONFIG_ZEPHCORE_ROLE_REPEATER OR CONFIG_ZEPHCORE_ROLE_ROOM_SERVER OR CONFIG_ZEPHCORE_ROLE_FORWARDER OR CONFIG_ZEPHCORE_ROLE_COMPANION)
  target_sources(app PRIVATE
    helpers/cli_parse.cpp
  )
endif()

if(CONFIG_ZEPHTACORE_MESHTASTIC)
  target_sources(app PRIVATE
    helpers/meshtastic/MtWire.cpp
    helpers/meshtastic/MtBridge.cpp
    helpers/meshtastic/MtTrace.cpp
    helpers/meshtastic/MtPki.cpp
    helpers/meshtastic/MtConfig.cpp
  )
endif()
