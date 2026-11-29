# Prompt в две строки (цвета Westside):
#   ★ onz  ~/projects/BaphOS  main*
#   ❯
# Стрелка оранжевая; если прошлая команда упала — перед ней код ошибки (красным).
function fish_prompt
    set -l last $status
    set -l orange (set_color E8892B)
    set -l green (set_color 8DB04E)
    set -l red (set_color C43A2F)
    set -l paper (set_color F2E2C4)
    set -l dust (set_color 9A8670)
    set -l off (set_color normal)

    set -g __fish_git_prompt_showdirtystate 1
    set -g __fish_git_prompt_char_dirtystate '*'
    set -g __fish_git_prompt_color_branch 9A8670
    set -l git (fish_vcs_prompt ' %s' 2>/dev/null)

    echo
    echo -s $orange '★ ' $paper $USER ' ' $green (prompt_pwd --full-length-dirs 2) $dust $git $off
    if test $last -ne 0
        echo -n -s $red "[$last] ❯ " $off
    else
        echo -n -s $orange '❯ ' $off
    end
end
