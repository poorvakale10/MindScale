import xml.etree.ElementTree as ET

tree = ET.parse('course_catalog.xml')
root = tree.getroot()

print("--- Query Outputs ---")

# Query 1: Retrieve all courses taught by a specific instructor. (XPath)
print("\n1. XPath: /catalog/course[instructor='Dr. Elena Rostova'] (Courses taught by Dr. Elena Rostova)")
for course in root.findall(".//course[instructor='Dr. Elena Rostova']"):
    print(f"- {course.find('title').text} (ID: {course.get('id')})")

# Query 2: Find courses scheduled on a particular date. (XPath)
print("\n2. XPath: /catalog/course[schedule/start_date='2026-05-01'] (Courses starting on 2026-05-01)")
for course in root.findall(".//course"):
    schedule = course.find('schedule')
    if schedule is not None and schedule.find('start_date').text == '2026-05-01':
        print(f"- {course.find('title').text}")

# Query 3: Retrieve titles of courses that have classes on 'Tuesday, Thursday'. (XPath)
print("\n3. XPath: /catalog/course[schedule/days='Tuesday, Thursday']/title (Courses on Tuesday, Thursday)")
for course in root.findall(".//course"):
    schedule = course.find('schedule')
    if schedule is not None and schedule.find('days').text == 'Tuesday, Thursday':
        print(f"- {course.find('title').text}")

# Query 4: Display the course catalog in a formatted output (Simulating XQuery formatting)
print("\n4. XQuery Simulation: Formatted output for catalog")
xquery_sim = """
<course_summary>
{
  for $c in doc("course_catalog.xml")/catalog/course
  return <course id="{$c/@id}">
           <name>{$c/title/text()}</name>
           <taught_by>{$c/instructor/text()}</taught_by>
         </course>
}
</course_summary>
"""
print("XQuery Expression:\n" + xquery_sim.strip())
print("\nOutput:")
print("<course_summary>")
for course in root.findall("course"):
    print(f'  <course id="{course.get("id")}">')
    print(f'    <name>{course.find("title").text}</name>')
    print(f'    <taught_by>{course.find("instructor").text}</taught_by>')
    print('  </course>')
print("</course_summary>")

# Query 5: Find all distinct instructors (Simulating XPath/XQuery distinct-values)
print("\n5. XPath/XQuery: distinct-values(/catalog/course/instructor) (List of Instructors)")
instructors = set()
for inst in root.findall(".//instructor"):
    instructors.add(inst.text)
for inst in list(instructors):
    print(f"- {inst}")
