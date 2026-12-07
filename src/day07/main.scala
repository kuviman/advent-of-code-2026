class Coords(val x: Int, val y: Int) {
  def +(other: Coords): Coords =
    Coords(x + other.x, y + other.y)
  def -(other: Coords): Coords =
    Coords(x - other.x, y - other.y)
  override def toString() =
    s"${x},${y}"
}

object Coords {
  def parse(s: String): Coords =
    val Array(x, y) = s.split(",")
    Coords(x.toInt, y.toInt)
  def between(a: Coords, b: Coords): Coords =
    Coords((a.x + b.x) / 2, (a.y + b.y) / 2)
}

class Location(val name: String) {
  var coords: Option[Coords] = None
  val on_set_coords: collection.mutable.ArrayBuffer[Coords => Unit] = collection.mutable.ArrayBuffer.empty
  def set_coords(coords: Coords): Unit =
    if this.coords.isDefined then return
    println(s"Found location ${name} = ${coords}")
    this.coords = Some(coords)
    for (f <- on_set_coords)
      f(coords)
    on_set_coords.clear()
  def when_known(f: Coords => Unit) =
    coords match {
      case None => on_set_coords.append(f)
      case Some(coords) => f(coords)
    }
}

sealed trait PartArg

case object Part1 extends PartArg
case object Part2 extends PartArg

class Args(val part: PartArg, val input_file: String)
object Args {
  def parse(args: Seq[String]): Args =
    var part: PartArg = Part1
    var input_file = "example.txt"
    for (arg <- args)
      arg match {
        case "--part1" => part = Part1
        case "--part2" => part = Part2
        case _ => input_file = s"${arg}.txt"
      }
    Args(part, input_file)
}

@main def main(raw_args: String*) =
  val args = Args.parse(raw_args)
  val input = io.Source.fromFile(s"src/day07/${args.input_file}").getLines()
  val locations = collection.mutable.Map.empty[String, Location]
  val get_location = name => locations.getOrElseUpdate(name, Location(name))
  for (line <- input)
    val Array(name, description) = line.split(" is ")
    description match {
      case s"at ${coordsS}" =>
        get_location(name).set_coords(Coords.parse(coordsS))
      case s"between ${a} and ${b}" =>
        get_location(a).when_known(a_coords =>
            get_location(b).when_known(b_coords =>
                get_location(name).set_coords(Coords.between(a_coords, b_coords))
            )
        )
        get_location(a).when_known(a_coords =>
            get_location(name).when_known(coords =>
                get_location(b).set_coords(coords + (coords - a_coords))
            )
        )
        get_location(b).when_known(b_coords =>
            get_location(name).when_known(coords =>
                get_location(a).set_coords(coords + (coords - b_coords))
            )
        )
      case s"${deltaS} from ${v}" =>
        val delta = Coords.parse(deltaS)
        get_location(v).when_known(v_coords =>
            get_location(name).set_coords(v_coords + delta)
        )
        get_location(name).when_known(coords =>
            get_location(v).set_coords(coords - delta)
        )
    }
  val location_to_find = args.part match {
    case Part1 => "SHOVEL"
    case Part2 => "X"
  }
  println(get_location(location_to_find).coords)
