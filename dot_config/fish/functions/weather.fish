function weather --description 'What is the weather?'
    set location (string escape --style=url "$argv")
    echo "http://wttr.in/$location"
    curl -fsSL --max-time 10 --connect-timeout 5 "http://wttr.in/$location"
end
