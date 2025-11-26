#!/bin/bash
# Resume Parser (PDF + DOC + DOCX + TXT)

# Download dependencies if not present:
# sudo apt install poppler-utils
# sudo apt install pandoc

# Update your package list(if errors pops up, then install again):
# sudo apt update

INPUT_DIR="resumes"
TEMP_DIR="converted"
OUTPUT_CSV="summary.csv"
SKILL_FILE="skills.txt"
ANON_DIR="anon_resumes"

mkdir -p "$TEMP_DIR"
mkdir -p "$ANON_DIR"

# Predefined skills list
cat <<EOF > $SKILL_FILE
python
java
c
c++
javascript
sql
html
css
aws
docker
linux
react
node
EOF

# CSV Header
echo "Candidate,Email,Phone,Skills" > "$OUTPUT_CSV"

# Convert ANY file → .txt inside TEMP_DIR
convert_to_text() {
    input="$1"
    base=$(basename "$input")
    name="${base%.*}"
    extension="${base##*.}"

    output="$TEMP_DIR/$name.txt"

    case "$extension" in
        pdf|PDF)
            pdftotext "$input" "$output"
            ;;
        doc|DOC|docx|DOCX)
            pandoc "$input" -t plain -o "$output"
            ;;
        txt|TXT)
            cp "$input" "$output"
            ;;
        *)
            echo "Skipping unsupported file: $base"
            return 1
            ;;
    esac

    echo "$output"
}

# Process each file
for file in "$INPUT_DIR"/*; do
    
    converted=$(convert_to_text "$file")
    if [ "$?" -ne 0 ]; then
        continue
    fi

    filename=$(basename "$converted" .txt)
    echo "Processing $filename ..."

    # Extract Email
    EMAIL=$(grep -Eo "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,4}" "$converted" \
        | head -n 1)

    # Extract Phone
    PHONE=$(grep -Eo "(\+91[- ]?)?[0-9]{10}|[0-9]{3}[- )][0-9]{3}[- ]?[0-9]{4}" \
        "$converted" | head -n 1)

    # Extract Skills
    SKILLS_FOUND=""
    while read skill; do
        if grep -iq "$skill" "$converted"; then
            SKILLS_FOUND="$SKILLS_FOUND$skill;"
        fi
    done < $SKILL_FILE

    [ -z "$SKILLS_FOUND" ] && SKILLS_FOUND="None"

    # Add row to CSV
    echo "$filename,$EMAIL,$PHONE,$SKILLS_FOUND" >> "$OUTPUT_CSV"

    # Anonymize Name
    sed "1s/.*/Candidate_$filename/" "$converted" \
        > "$ANON_DIR/${filename}_anon.txt"

done

# Skill Frequency using awk
echo
echo "Skill Frequency Breakdown:"
echo "---------------------------"

cat "$OUTPUT_CSV" \
| awk -F, 'NR>1 {split($4,a,";"); for(i in a) if(a[i]!="") print a[i];}' \
| sort | uniq -c | sort -nr

echo
echo "Processing Complete."
