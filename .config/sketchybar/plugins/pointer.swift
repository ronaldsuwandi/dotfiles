// prints the mouse position as "x y", used by pointer_on.sh. compiled to ./pointer by sketchybarrc
import CoreGraphics
if let p = CGEvent(source: nil)?.location { print(p.x, p.y) }
