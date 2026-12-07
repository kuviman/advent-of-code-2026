import collection.mutable.Map
import collection.mutable.ArrayBuffer
import collection.mutable.Set
import scala.util.control.Breaks
val mybreaks = new Breaks
import mybreaks.{break, breakable}

type Id = String

/**
 * a1 * var1 + a2 * v2 = value
 */
class Equation {
  val vars: Map[Id, Double] = Map.empty
  var value: Double = 0
  override def toString() =
    var result = ""
    var first = true
    for ((id, k) <- vars.iterator)
      if k != 0 then
        if first then
          first = false
        else
          result += " + "
        result += s"${k} * ${id}"
    result += s" = ${value}"
    result
}

class Solver {
  val equations: ArrayBuffer[Equation] = ArrayBuffer.empty
  def solve(): Map[Id, Double] =
    println("original equations:")
    for (equation <- equations)
      println(equation)
    val ids: Set[Id] = Set.empty
    for (equation <- equations)
      for (v <- equation.vars.keySet)
        ids.add(v)
    var processedEquations = 0
    for (id <- ids)
      equations.indexWhere(equation => equation.vars.get(id) match {
         case None => false
         case Some(k) => k != 0
      }, processedEquations) match {
        case -1 => ()
        case idx =>
          {
            val t = equations(idx)
            equations(idx) = equations(processedEquations)
            equations(processedEquations) = t
          }
          val equation = equations(processedEquations)
          processedEquations += 1
          for (other <- equations)
            if !other.eq(equation) then
              other.vars.get(id) match {
                case None => ()
                case Some(other_k_id) =>
                  val k = -other_k_id / equation.vars(id)
                  for (other_id <- equation.vars.keySet.union(other.vars.keySet))
                    other.vars(other_id) = other.vars.getOrElse(other_id, 0.0)
                      + equation.vars.getOrElse(other_id, 0.0) * k
                  other.vars.remove(id)
                  other.value += equation.value * k
              }
      }
    val values: Map[Id, Double] = Map.empty
    println("final equations:")
    for (equation <- equations)
      println(equation)
    for (equation <- equations.slice(0, processedEquations).reverse)
      println(s"solved $equation")
      breakable {
        val (id, id_k) = equation.vars.find((_, x) => x != 0).get
        var value = equation.value
        for ((other_id, other_k) <- equation.vars)
          if other_id != id && other_k != 0 then
            val other_value = values.get(other_id) match {
              case None => break ()
              case Some(x) => x
            }
            value -= other_value * other_k
        value /= id_k
        println(s"$id = $value")
        values(id) = value
      }
    values
}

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

class Location(val name: String, val x: Id, val y: Id)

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
  val locations = Map.empty[String, Location]
  val get_location = name => locations.getOrElseUpdate(
    name,
    Location(name, s"${name}.x", s"${name}.y"),
  )
  val solver = Solver()
  for (line <- input)
    val Array(name, description) = line.split(" is ")
    val location = get_location(name)
    description match {
      case s"at ${coordsS}" =>
        val coords = Coords.parse(coordsS)
        // location = coords
        {
          val equation = Equation()
          equation.vars(location.x) = 1
          equation.value = coords.x
          solver.equations.append(equation)
        }
        {
          val equation = Equation()
          equation.vars(location.y) = 1
          equation.value = coords.y
          solver.equations.append(equation)
        }
      case s"between ${a_name} and ${b_name}" =>
        val a = get_location(a_name)
        val b = get_location(b_name)
        // location = (a + b) / 2
        // location * 2 - a - b = 0
        {
          val equation = Equation()
          equation.vars(location.x) = 2
          equation.vars(a.x) = -1
          equation.vars(b.x) = -1
          equation.value = 0
          solver.equations.append(equation)
        }
        {
          val equation = Equation()
          equation.vars(location.y) = 2
          equation.vars(a.y) = -1
          equation.vars(b.y) = -1
          equation.value = 0
          solver.equations.append(equation)
        }
      case s"${deltaS} from ${other_name}" =>
        val other = get_location(other_name)
        val delta = Coords.parse(deltaS)
        // location = other + delta
        // location - other = delta
        {
          val equation = Equation()
          equation.vars(location.x) = 1
          equation.vars(other.x) = -1
          equation.value = delta.x
          solver.equations.append(equation)
        }
        {
          val equation = Equation()
          equation.vars(location.y) = 1
          equation.vars(other.y) = -1
          equation.value = delta.y
          solver.equations.append(equation)
        }
    }
  val values = solver.solve()
  for (location <- locations.values)
    print(location.name)
    print(": ")
    print(values.get(location.x))
    print(", ")
    print(values.get(location.y))
    println()
  val location_to_find = args.part match {
    case Part1 => "SHOVEL"
    case Part2 => "X"
  }
  val location = get_location(location_to_find)
  val coords = Coords(values(location.x).toInt, values(location.y).toInt)
  println(coords)
