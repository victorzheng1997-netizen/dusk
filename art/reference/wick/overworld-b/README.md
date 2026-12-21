# Adult Wick in the overworld

Vic chose the original B in B.png, including the swept violet mane. Use that silhouette for new adult poses. The [fight poses](../battle-b/README.md), [city Wick](../city-b/README.md) and [puppy](../puppy-b/README.md) follow the same look. The dialogue portraits have separate sources.

The walk and side sheets cover travel. The act and rest sheets cover story poses. The game uses 34 individual frames in `game/art/world/chars/wick`. Left mirrors right. The seated breathing and blink frames share the seated pose's contact points.

When changing the flame tip, update the texture coordinates in `game/world/follower.gd` and check the cutaways in `game/world/paper_stage.gd`. Run `tools/test.sh --only=test_follower` and record `tools/shoot.sh --resolution=1280x720 tools/shots/wick_overworld.json build/wick-review` to check the petting scene, walking and Rook comforting Wick.
